"""Prepare isolated Py source-only headless test from official public commits.

Graphic repositories are private; test-only empty graphics mods satisfy
dependencies in the headless engine, which does not load their image assets.
This is not a substitute for testing the complete portal release in a client.
"""

import json
import subprocess
import sys
import tempfile
from pathlib import Path


PINS = {
    "pycoalprocessing": "d41802ffaaea986bdb84996bcfc0e2b00d05c108",
    "pyindustry": "f16315f6fe64e79030b27b7a2ba441c903bf8644",
    "pyfusionenergy": "39c49f018aa49a3598df32c1ceef95b2bf971da7",
    "pyhightech": "cfbb72b43f63386f6581827868cd4f433184c6b4",
    "pyrawores": "8c5fe2a5069b7f67f4efca53cfffce8714c2af43",
    "pypetroleumhandling": "76c07a5b7f3ee19b44b7b8118680078b189ee932",
    "pyalienlife": "fa5200aefb419bf1ac55832e3ca0d0b2ef0e116f",
    "pyalternativeenergy": "2209166ec087cc500cba2a354bbb3700b4683f91",
    "pypostprocessing": "ae6590133d0af49ac81aae59659a06511c9d56c5"
}

# Official source repository linked from the Factorio mod portal, pinned for
# reproducible Hard Mode defaults.
HARD_MODE_PINS = {
    "pyhardmode": "7275fd11585513ac912f66fad34745358f5b28d6",
    "enable-all-feature-flags": "33020f0bd007991d1121cc66f32b310960b00b58",
}

GRAPHICS = [
    "pycoalprocessinggraphics", "pyindustrygraphics", "pyfusionenergygraphics",
    "pyhightechgraphics", "pyraworesgraphics", "pypetroleumhandlinggraphics",
    "pyalienlifegraphics", "pyalienlifegraphics2", "pyalienlifegraphics3",
    "pyalternativeenergygraphics",
]


def fetch_pinned_git(url, ref, path):
    """Export exactly the pinned commit without relying on archive endpoints."""
    with tempfile.TemporaryDirectory() as directory:
        repo = Path(directory) / "source"
        repo.mkdir()
        subprocess.run(["git", "-C", str(repo), "init", "-q"], check=True)
        subprocess.run(["git", "-C", str(repo), "fetch", "--no-tags", "--depth=1", url, ref], check=True)
        commit = subprocess.check_output(["git", "-C", str(repo), "rev-parse", "FETCH_HEAD"], text=True).strip()
        if commit != ref:
            raise RuntimeError(f"Expected {ref}, got {commit}")
        archive = Path(directory) / "source.tar"
        subprocess.run(["git", "-C", str(repo), "archive", "--format=tar", "-o", str(archive), commit], check=True)
        subprocess.run(["tar", "-xf", str(archive), "-C", str(path)], check=True)


def main():
    directory = Path(sys.argv[1]).resolve()
    mods = directory / "mods"
    mods.mkdir(parents=True)
    hard_mode = len(sys.argv) > 2 and sys.argv[2] == "pyhm"
    sources = {
        name: f"https://github.com/pyanodon/{name}/archive/{ref}.tar.gz"
        for name, ref in PINS.items()
    }
    if hard_mode:
        sources.update({
            name: f"https://git.gay/reowned-factorio-mods/{name}.git"
            for name in HARD_MODE_PINS
        })

    for name, url in sources.items():
        path = mods / name
        path.mkdir()
        if name in HARD_MODE_PINS:
            # The host's tarball endpoint can fail while Git fetch still works.
            fetch_pinned_git(url, HARD_MODE_PINS[name], path)
            url += "@" + HARD_MODE_PINS[name]
        else:
            archive = directory / f"{name}.tar.gz"
            subprocess.run(["curl", "-fsSL", "--retry", "3", "-o", str(archive), url], check=True)
            subprocess.run(["tar", "-xzf", str(archive), "--strip-components=1", "-C", str(path)], check=True)
            archive.unlink()
        info = json.loads((path / "info.json").read_text(encoding="utf-8"))
        print(f"{name} {info['version']} {url}", flush=True)

    for name in GRAPHICS:
        path = mods / name
        path.mkdir()
        (path / "info.json").write_text(json.dumps({
            "name": name, "version": "3.1.1", "title": name + " (test-only asset placeholder)",
            "author": "pyLights test fixture", "factorio_version": "2.1", "dependencies": ["base"]
        }), encoding="utf-8")

    # Only named modules participate; no personal saves or settings.
    (mods / "pylights").symlink_to(Path(__file__).resolve().parents[1], target_is_directory=True)
    (mods / "mod-list.json").write_text(json.dumps({
        "mods": [{"name": name, "enabled": True} for name in ["base", "pylights", *sources, *GRAPHICS]]
        + [{"name": name, "enabled": False} for name in ["space-age", "quality", "elevated-rails", "recycler"]]
    }), encoding="utf-8")
    (directory / "config.ini").write_text(
        "[path]\nread-data=__PATH__executable__/../../data\n"
        f"write-data={directory.as_posix()}\n\n[other]\ncheck_updates=false\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
