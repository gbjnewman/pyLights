"""Check resolved English technology names and descriptions from Factorio."""

import json
import sys
from pathlib import Path


def main():
    locale = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))

    for index, size in enumerate(("small", "medium", "large", "huge"), 1):
        name = f"pylights-floodlighting-{index}"
        expected_name = f"Floodlighting {index}"
        expected_description = f"Unlocks {size} directional floodlights."
        assert locale["names"].get(name) == expected_name, (name, locale["names"].get(name))
        assert locale["descriptions"].get(name) == expected_description, (name, locale["descriptions"].get(name))
        print(f"PASS: {expected_name}: {expected_description}")


if __name__ == "__main__":
    main()
