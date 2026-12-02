"""Write an isolated Factorio 2.1.25 test mod-settings.dat (never use on an existing mods directory)."""

import struct
import sys
from pathlib import Path


def dictionary(entries):
    result = b"\x05\x00" + struct.pack("<I", len(entries))
    for key, value in entries.items():
        encoded = key.encode("utf-8")
        assert 0 < len(encoded) < 255
        result += bytes((0, len(encoded))) + encoded + value
    return result


def write_settings(path, enabled):
    setting = dictionary({"value": bytes((1, 0, int(enabled)))})
    tree = dictionary({
        "startup": dictionary({"pylights-extended-light-search-distance": setting}),
        "runtime-global": dictionary({}),
        "runtime-per-user": dictionary({}),
    })
    # Version header followed by the false flag and property tree.
    path.write_bytes(struct.pack("<4H?", 2, 1, 25, 0, False) + tree)


if __name__ == "__main__":
    assert sys.argv[2] in ("on", "off")
    path = Path(sys.argv[1])
    if path.exists():
        raise FileExistsError(path)
    write_settings(path, sys.argv[2] == "on")
