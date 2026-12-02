"""Run the same isolated graphical benchmark with extended light search off/on.

Requires a full Factorio 2.1.25 client, not the headless server.
No existing player configuration, mod settings or saves are used.
"""

import argparse
import json
import shutil
import socket
import subprocess
import time
import zipfile
from pathlib import Path

from write_test_mod_settings import write_settings


def run(command, log):
    try:
        with log.open("w", encoding="utf-8") as output:
            subprocess.run(command, stdout=output, stderr=subprocess.STDOUT, check=True)
    except subprocess.CalledProcessError:
        print(log.read_text(encoding="utf-8", errors="replace"))
        raise


def create_save(common, work):
    settings = work / "server-settings.json"
    template = Path(common[0]).parents[2] / "data" / "server-settings.example.json"
    server_settings = json.loads(template.read_text(encoding="utf-8"))
    server_settings.update({
        "name": "pyLights graphics benchmark",
        "visibility": {"public": False, "lan": False},
        "auto_pause": False,
        "require_user_verification": False,
        "autosave_interval": 0,
    })
    settings.write_text(json.dumps(server_settings), encoding="utf-8")
    # Bind only to localhost on a free UDP port; do not interact with an existing server.
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    log = work / "create.log"
    save = work / "saves" / "pylights-fps.zip"
    save.parent.mkdir()
    with log.open("w", encoding="utf-8") as output:
        process = subprocess.Popen(common + [
            "--start-server-load-scenario", "pylights-fps",
            "--map-gen-seed", "123456", "--server-settings", str(settings),
            "--bind", "127.0.0.1", "--port", str(port),
        ], stdin=subprocess.PIPE, stdout=output, stderr=subprocess.STDOUT)
        try:
            deadline = time.monotonic() + 60
            while time.monotonic() < deadline:
                if zipfile.is_zipfile(save):
                    break
                if process.poll() is not None:
                    raise RuntimeError(f"Server stopped; check {log}")
                time.sleep(0.25)
            else:
                raise RuntimeError(f"Timed out waiting for benchmark save; check {log}")
        finally:
            process.terminate()
            try:
                process.wait(timeout=10)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()
    with zipfile.ZipFile(save) as archive:
        if archive.testzip() is not None:
            raise RuntimeError(f"Invalid benchmark save: {save}")
    return save

def prepare(root, work, mode):
    work.mkdir(parents=True)
    mods = work / "mods"
    mod = mods / "pylights"
    mod.mkdir(parents=True)
    for path in root.glob("*.lua"):
        shutil.copy2(path, mod)
    shutil.copy2(root / "info.json", mod)
    for name in ("graphics", "prototypes", "locale"):
        shutil.copytree(root / name, mod / name)
    (mods / "mod-list.json").write_text(json.dumps({
        "mods": [{"name": "base", "enabled": True}, {"name": "pylights", "enabled": True}] + [
            {"name": name, "enabled": False}
            for name in ("space-age", "quality", "elevated-rails", "recycler")
        ]
    }), encoding="utf-8")
    write_settings(mods / "mod-settings.dat", mode == "on")
    scenario = work / "scenarios" / "pylights-fps"
    shutil.copytree(root / "tests" / "graphics-benchmark", scenario)
    config = work / "config.ini"
    config.write_text(
        "[path]\nread-data=__PATH__executable__/../../data\n"
        f"write-data={work.as_posix()}\n\n[other]\ncheck_updates=false\n",
        encoding="utf-8",
    )
    return config, mods


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("factorio", type=Path, help="Path to the Factorio graphical executable")
    parser.add_argument("--output", type=Path, default=Path("graphics-benchmark-results"))
    parser.add_argument("--prepare-only", action="store_true", help="Generate and verify headless test saves only")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    for mode in ("off", "on"):
        work = output / mode
        config, mods = prepare(root, work, mode)
        common = [
            str(args.factorio.resolve()), "-c", str(config), "--mod-directory", str(mods)
        ]
        print(f"Preparing identical nighttime test scene (extended search {mode})", flush=True)
        save = create_save(common, work)
        if args.prepare_only:
            load_log = work / "load.log"
            run(common + ["--test-save", str(save), "--test-ticks", "5"], load_log)
            if "pyLights FPS scene: camera positioned" not in load_log.read_text(encoding="utf-8"):
                raise RuntimeError(f"Camera placement not verified; check {load_log}")
            continue
        print(f"Benchmarking graphical client (extended search {mode})", flush=True)
        run(common + [
            "--benchmark-graphics", str(save), "--benchmark-ticks", "1800",
            "--output-perf-stats", str(work / "render-stats.txt"),
            "--window-size", "1920x1080", "--fullscreen=false",
            "--force-graphics-preset", "high", "--disable-audio",
        ], work / "graphics.log")
        stats = work / "render-stats.txt"
        if not stats.is_file() or stats.stat().st_size == 0:
            raise RuntimeError(f"Missing graphics statistics; check {work / 'graphics.log'}")
    print(f"Results: {output}")


if __name__ == "__main__":
    main()
