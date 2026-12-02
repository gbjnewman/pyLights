"""Build and verify the versioned Factorio mod ZIP from release files only."""

import argparse
import json
import re
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]


def release_files(root):
    info = json.loads((root / "info.json").read_text(encoding="utf-8"))
    name, version = info["name"], info["version"]
    assert re.fullmatch(r"[A-Za-z0-9_-]+", name), name
    assert re.fullmatch(r"\d+\.\d+\.\d+", version), version
    changelog = (root / "changelog.txt").read_text(encoding="utf-8")
    assert changelog.splitlines()[1] == f"Version: {version}", "Changelog version mismatch"

    files = [
        root / name for name in (
            "info.json", "changelog.txt", "thumbnail.png", "LICENSE",
            "control.lua", "data.lua", "data-final-fixes.lua", "settings.lua",
            "tests/lighting.lua",
        )
    ]
    for directory, pattern in (
        ("prototypes", "*.lua"), ("locale", "*.cfg"), ("graphics", "*.png"),
    ):
        paths = sorted((root / directory).rglob(pattern))
        assert paths, f"No release files in {directory}"
        files.extend(paths)
    # Include normal Factorio migration files if added in a future release.
    if (root / "migrations").is_dir():
        for pattern in ("*.lua", "*.json"):
            files.extend(sorted((root / "migrations").rglob(pattern)))
    for path in files:
        assert path.is_file(), f"Missing release file: {path}"
    return f"{name}_{version}", files


def verify(root, archive_path):
    folder, files = release_files(root)
    assert archive_path.name == f"{folder}.zip", "Archive filename does not match source version"
    expected = {f"{folder}/{path.relative_to(root).as_posix()}": path for path in files}
    with ZipFile(archive_path) as archive:
        names = archive.namelist()
        assert len(names) == len(expected) and set(names) == set(expected), "Missing, duplicate or unexpected ZIP entries"
        assert archive.testzip() is None, "Invalid release ZIP"
        for name, path in expected.items():
            assert archive.read(name) == path.read_bytes(), f"Archive contents differ from source: {name}"
    print(f"Verified {archive_path.name}: {len(expected)} files match source")


def build(root):
    folder, files = release_files(root)
    output = root / "dist" / f"{folder}.zip"
    output.parent.mkdir(exist_ok=True)
    with ZipFile(output, "w", compression=ZIP_DEFLATED, compresslevel=9) as archive:
        for path in sorted(files):
            entry = ZipInfo(f"{folder}/{path.relative_to(root).as_posix()}")
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, path.read_bytes(), compress_type=ZIP_DEFLATED, compresslevel=9)
    verify(root, output)
    print(f"{output} ({output.stat().st_size:,} bytes, {len(files)} files)")
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify", type=Path)
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args()
    if args.verify:
        verify(args.root.resolve(), args.verify)
    else:
        build(args.root.resolve())


if __name__ == "__main__":
    main()
