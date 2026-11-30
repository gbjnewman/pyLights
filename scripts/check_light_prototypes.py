"""Validate pyLights prototypes from Factorio's generated data dump."""

import json
import sys
from pathlib import Path


TIERS = {
    "small": {"footprint": 1, "radius": 16},
    "medium": {"footprint": 2, "radius": 32},
    "large": {"footprint": 3, "radius": 48},
    "huge": {"footprint": 4, "radius": 75},
}

DIRECTIONS = {
    "north": {"rotation": 0.0, "offset": (0.0, -1.0)},
    "east": {"rotation": 0.25, "offset": (1.0, 0.0)},
    "south": {"rotation": 0.5, "offset": (0.0, 1.0)},
    "west": {"rotation": 0.75, "offset": (-1.0, 0.0)},
}

DIAGNOSTIC_LIGHTS = {
    "pylights-test-cone": {"size": 2, "picture_scale": 2},
    "pylights-test-size-8": {"size": 8, "picture_scale": 2},
    "pylights-test-size-16": {"size": 16, "picture_scale": 2},
    "pylights-test-size-32": {"size": 32, "picture_scale": 2},
    "pylights-test-size-75": {"size": 75, "picture_scale": 2},
    "pylights-test-scale-4": {"size": 2, "picture_scale": 4},
    "pylights-test-scale-6": {"size": 2, "picture_scale": 6},
    "pylights-test-scale-8": {"size": 2, "picture_scale": 8},
    "pylights-test-scale-10": {"size": 2, "picture_scale": 10},
    "pylights-test-shift-zero": {
        "size": 2,
        "picture_scale": 10,
        "shift": (0.0, 0.0),
    },
}


def vector(value):
    if isinstance(value, list):
        return tuple(float(component) for component in value)
    if isinstance(value, dict):
        return (
            float(value.get("x", value.get("1", 0))),
            float(value.get("y", value.get("2", 0))),
        )
    raise AssertionError(f"Unexpected vector representation: {value!r}")


def close(actual, expected):
    return abs(float(actual) - float(expected)) < 1e-6


def check_light_picture(picture, expected_scale):
    assert picture["filename"] == "__core__/graphics/light-cone.png"
    assert close(picture["scale"], expected_scale)

    # Factorio's data dump canonicalizes some square sprites to one size field.
    if "size" in picture:
        assert close(picture["size"], 200)
    else:
        assert close(picture["width"], 200)
        assert close(picture["height"], 200)


def check():
    dump_path = Path(sys.argv[1])
    data = json.loads(dump_path.read_text(encoding="utf-8"))
    lamps = data["lamp"]
    items = data["item"]
    recipes = data["recipe"]

    checked = 0

    for tier, spec in TIERS.items():
        item_name = f"pylights-{tier}"

        assert item_name in items, f"Missing item: {item_name}"
        assert item_name in recipes, f"Missing recipe: {item_name}"
        assert items[item_name]["place_result"] == f"{item_name}-north"

        for direction, direction_spec in DIRECTIONS.items():
            entity_name = f"{item_name}-{direction}"
            assert entity_name in lamps, f"Missing lamp prototype: {entity_name}"

            lamp = lamps[entity_name]
            light = lamp["light"]

            assert light["type"] == "oriented", entity_name
            check_light_picture(light["picture"], 2)
            assert close(light.get("rotation_shift", 0), direction_spec["rotation"])
            assert close(light["size"], spec["radius"])
            assert close(light["intensity"], 1.0)

            offset = direction_spec["offset"]
            footprint = spec["footprint"]
            expected_shift = (
                offset[0] * footprint / 2,
                offset[1] * footprint / 2,
            )
            actual_shift = vector(light["shift"])
            assert all(close(a, b) for a, b in zip(actual_shift, expected_shift)), (
                entity_name,
                actual_shift,
                expected_shift,
            )

            checked += 1

    # Check the diagnostic prototypes against their controlled test matrix.
    for name, spec in DIAGNOSTIC_LIGHTS.items():
        assert name in lamps, f"Missing diagnostic lamp: {name}"

        lamp = lamps[name]
        light = lamp["light"]

        assert light["type"] == "oriented", name
        check_light_picture(light["picture"], spec["picture_scale"])
        expected_shift = spec.get("shift", (0.0, -13.0))
        assert vector(light["shift"]) == expected_shift
        assert close(light["size"], spec["size"])
        assert close(light["intensity"], 0.6)
        assert close(light.get("minimum_darkness", 0.0), 0.0)
        assert lamp["energy_source"]["type"] == "void"
        assert lamp["always_on"] is True

    custom_input = data["custom-input"]["pylights-rotate-floodlight"]
    assert custom_input["linked_game_control"] == "rotate"

    control = (Path(__file__).resolve().parents[1] / "control.lua").read_text(
        encoding="utf-8"
    )
    assert 'script.on_event("pylights-rotate-floodlight"' in control
    assert "script.on_event(defines.events.on_tick" not in control
    assert "script.on_nth_tick" not in control

    print(f"PASS: {checked} directional floodlight prototypes.")
    print(f"PASS: {len(DIAGNOSTIC_LIGHTS)} controlled diagnostic light variants.")
    print("PASS: linked Rotate control and event-driven handler.")
    print("PASS: no tick polling is registered.")


if __name__ == "__main__":
    check()
