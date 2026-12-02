"""Build the versioned Factorio mod ZIP from release files only."""

import json
import re
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


def main():
    root = Path(__file__).resolve().parents[1]
    info = json.loads((root / "info.json").read_text(encoding="utf-8"))
    name = info["name"]
    version = info["version"]
    assert re.fullmatch(r"[A-Za-z0-9_-]+", name), name
    assert re.fullmatch(r"\d+\.\d+\.\d+", version), version
    changelog = (root / "changelog.txt").read_text(encoding="utf-8")
    assert changelog.splitlines()[1] == f"Version: {version}", "Changelog version mismatch"

    files = [
        root / path for path in (
            "info.json", "changelog.txt", "thumbnail.png",
            "control.lua", "data.lua", "data-final-fixes.lua", "settings.lua",
            # The opt-in headless regression hook in control.lua uses this file.
            "tests/lighting.lua",
        )
    ]
    for directory, pattern in (
        ("prototypes", "*.lua"), ("locale", "*.cfg"), ("graphics", "*.png"),
    ):
        paths = sorted((root / directory).rglob(pattern))
        assert paths, f"No release files in {directory}"
        files.extend(paths)
    if (root / "LICENSE").is_file():
        files.append(root / "LICENSE")

    folder = f"{name}_{version}"
    output = root / "dist" / f"{folder}.zip"
    output.parent.mkdir(exist_ok=True)
    with ZipFile(output, "w", compression=ZIP_DEFLATED, compresslevel=9) as archive:
        for path in sorted(files):
            assert path.is_file(), f"Missing release file: {path}"
            # Stable archive metadata lets a failed upload be retried byte-for-byte.
            entry = ZipInfo(f"{folder}/{path.relative_to(root).as_posix()}")
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, path.read_bytes(), compress_type=ZIP_DEFLATED, compresslevel=9)
    with ZipFile(output) as archive:
        assert archive.testzip() is None, "Invalid release ZIP"
        assert len(archive.namelist()) == len(files), "Duplicate or missing archive entries"
    print(f"{output} ({output.stat().st_size:,} bytes, {len(files)} files)")


if __name__ == "__main__":
    main()
