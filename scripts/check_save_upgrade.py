"""Create an isolated save using the real v0.1.15 ZIP, then test the candidate."""

import hashlib
import json
import shutil
import socket
import subprocess
import sys
import tempfile
import time
import zipfile
from pathlib import Path
from urllib.request import urlretrieve

ROOT = Path(__file__).resolve().parents[1]
BASELINE = "pylights_0.1.15.zip"
BASELINE_SHA256 = "a04c64f32eca2880f44ac7a5ad30bdf1643c992abc921ffcedf1345f150a3b52"
BASELINE_URL = "https://github.com/gbjnewman/pyLights/releases/download/v0.1.15/" + BASELINE


def run(factorio, work, candidate, baseline):
    work, candidate, baseline = work.resolve(), candidate.resolve(), baseline.resolve()
    mods = work / "mods"
    installed = mods / candidate.name
    assert installed.is_file() and installed.read_bytes() == candidate.read_bytes()
    assert not (mods / "pylights").exists(), "Only test an isolated candidate installation"
    assert hashlib.sha256(baseline.read_bytes()).hexdigest() == BASELINE_SHA256
    assert candidate.name != BASELINE
    scenario = work / "scenarios" / "pylights-upgrade"
    shutil.copytree(ROOT / "tests/upgrade-scenario", scenario)
    settings = json.loads((factorio.parents[2] / "data/server-settings.example.json").read_text())
    settings.update(name="pyLights upgrade test", visibility={"public": False, "lan": False},
                    auto_pause=False, require_user_verification=False, autosave_interval=0)
    server_settings = work / "upgrade-server-settings.json"
    server_settings.write_text(json.dumps(settings))
    save = work / "saves/pylights-upgrade.zip"
    save.parent.mkdir(exist_ok=True)
    assert not save.exists()
    common = [str(factorio), "--mod-directory", str(mods), "-c", str(work / "config.ini")]
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    installed.unlink()
    try:
        shutil.copyfile(baseline, mods / BASELINE)
        with (work / "upgrade-create.log").open("w") as output:
            process = subprocess.Popen(common + [
                "--start-server-load-scenario", "pylights-upgrade", "--map-gen-seed", "123456",
                "--server-settings", str(server_settings), "--bind", "127.0.0.1", "--port", str(port),
            ], stdout=output, stderr=subprocess.STDOUT)
            try:
                deadline = time.monotonic() + 120
                while not zipfile.is_zipfile(save):
                    if process.poll() is not None or time.monotonic() > deadline:
                        raise RuntimeError("Failed to create the published-version save")
                    time.sleep(.25)
            finally:
                process.terminate()
                try:
                    process.wait(timeout=15)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()
    finally:
        (mods / BASELINE).unlink(missing_ok=True)
        shutil.copyfile(candidate, installed)
    with (work / "upgrade-load.log").open("w") as output:
        subprocess.run(common + [
            "--test-save", str(save), "--test-arg", "pylights-upgrade", "--test-ticks", "600",
        ], stdout=output, stderr=subprocess.STDOUT, check=True, timeout=180)
    if "pyLights actual v0.1.15 save upgrade passed" not in (work / "upgrade-load.log").read_text():
        raise RuntimeError("Upgrade verification did not complete")
    print("PASS: real published v0.1.15 save upgraded to " + candidate.stem)


if __name__ == "__main__":
    factorio, work, candidate = map(Path, sys.argv[1:4])
    # An optional local copy is useful for an offline test; the digest is always checked.
    with tempfile.TemporaryDirectory() as directory:
        baseline = Path(sys.argv[4]) if len(sys.argv) > 4 else Path(directory) / BASELINE
        if len(sys.argv) == 4:
            urlretrieve(BASELINE_URL, baseline)
        try:
            run(factorio.resolve(), work, candidate, baseline)
        except Exception:
            for name in ("upgrade-create.log", "upgrade-load.log"):
                log = work / name
                if log.is_file():
                    print(log.read_text(errors="replace")[-12000:])
            raise
