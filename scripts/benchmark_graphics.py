"""Run the same isolated graphical benchmark with extended light search off/on.

Requires a full Factorio 2.1.25 client, not the headless server.
No existing player configuration, mod settings or saves are used.
"""

import argparse
import json
import shutil
import subprocess
from pathlib import Path

from write_test_mod_settings import write_settings


def run(command, log):
    with log.open("w", encoding="utf-8") as output:
        subprocess.run(command, stdout=output, stderr=subprocess.STDOUT, check=True)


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
        "mods": [{"name": "base", "enabled": True}, {"name": "pylights", "enabled": True}]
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
        run(common + [
            "--test-scenario", "pylights-fps", "--test-ticks", "180",
            "--map-gen-seed", "123456"
        ], work / "create.log")
        save = work / "saves" / "_autosave-pylights-fps.zip"
        if not save.is_file() or save.stat().st_size == 0:
            raise RuntimeError(f"Missing benchmark save; check {work / 'create.log'}")
        if args.prepare_only:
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
