"""Create an isolated save using the previous published release, then test the candidate."""

import argparse
import hashlib
import json
import re
import shutil
import socket
import subprocess
import tempfile
import time
import zipfile
from pathlib import Path
from urllib.request import Request, urlopen, urlretrieve

ROOT = Path(__file__).resolve().parents[1]
REPOSITORY = "gbjnewman/pyLights"


def published_baseline(version):
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        raise ValueError("Invalid baseline version: " + version)

    name = f"pylights_{version}.zip"
    api_url = f"https://api.github.com/repos/{REPOSITORY}/releases/tags/v{version}"
    request = Request(
        api_url,
        headers={
            "Accept": "application/vnd.github+json",
            "User-Agent": "pyLights-save-upgrade-test",
        },
    )
    with urlopen(request, timeout=30) as response:
        release = json.load(response)

    if release.get("tag_name") != f"v{version}" or release.get("draft") or release.get("prerelease"):
        raise RuntimeError(f"GitHub release v{version} is missing, a draft or a prerelease")

    assets = [asset for asset in release.get("assets", []) if asset.get("name") == name]
    if len(assets) != 1:
        raise RuntimeError(f"GitHub release v{version} does not have exactly one {name} asset")

    digest = assets[0].get("digest", "")
    if not re.fullmatch(r"sha256:[0-9a-f]{64}", digest):
        raise RuntimeError(f"GitHub release v{version} has no verifiable SHA-256 digest")

    download_url = f"https://github.com/{REPOSITORY}/releases/download/v{version}/{name}"
    return name, digest.removeprefix("sha256:"), download_url


def run(factorio, work, candidate, baseline, baseline_name, baseline_sha256, baseline_version):
    work, candidate, baseline = work.resolve(), candidate.resolve(), baseline.resolve()
    mods = work / "mods"
    installed = mods / candidate.name
    assert installed.is_file() and installed.read_bytes() == candidate.read_bytes()
    assert not (mods / "pylights").exists(), "Only test an isolated candidate installation"
    assert hashlib.sha256(baseline.read_bytes()).hexdigest() == baseline_sha256
    with zipfile.ZipFile(baseline) as archive:
        baseline_info = json.loads(archive.read(f"pylights_{baseline_version}/info.json"))
    if baseline_info.get("name") != "pylights" or baseline_info.get("version") != baseline_version:
        raise RuntimeError("Downloaded baseline archive metadata does not match its published version")
    assert candidate.name != baseline_name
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
        shutil.copyfile(baseline, mods / baseline_name)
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
        (mods / baseline_name).unlink(missing_ok=True)
        shutil.copyfile(candidate, installed)
    with (work / "upgrade-load.log").open("w") as output:
        subprocess.run(common + [
            "--test-save", str(save), "--test-arg", "pylights-upgrade", "--test-ticks", "600",
        ], stdout=output, stderr=subprocess.STDOUT, check=True, timeout=180)
    if "pyLights save upgrade passed" not in (work / "upgrade-load.log").read_text():
        raise RuntimeError("Upgrade verification did not complete")
    print(f"PASS: real published v{baseline_version} save upgraded to {candidate.stem}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("factorio", type=Path)
    parser.add_argument("work", type=Path)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("--baseline", type=Path)
    parser.add_argument("--baseline-version", required=True)
    args = parser.parse_args()

    try:
        baseline_name, baseline_sha256, download_url = published_baseline(args.baseline_version)
        with tempfile.TemporaryDirectory() as directory:
            baseline = args.baseline or Path(directory) / baseline_name
            if args.baseline is None:
                urlretrieve(download_url, baseline)
            run(
                args.factorio,
                args.work,
                args.candidate,
                baseline,
                baseline_name,
                baseline_sha256,
                args.baseline_version,
            )
    except Exception:
        for name in ("upgrade-create.log", "upgrade-load.log"):
            log = args.work / name
            if log.is_file():
                print(log.read_text(errors="replace")[-12000:])
        raise
