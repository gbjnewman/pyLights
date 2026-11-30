"""Validate pyLights prototypes from Factorio's generated data dump."""

import json
import sys
from pathlib import Path


ICON_SIZE = 128

TIERS = {
    "small": {"footprint": 1, "beam_scale": 2.5},
    "medium": {"footprint": 2, "beam_scale": 5},
    "large": {"footprint": 3, "beam_scale": 7.5},
    "huge": {"footprint": 4, "beam_scale": 10},
}

DIRECTIONS = {
    "north": {"rotation": 0.0, "offset": (0.0, -1.0)},
    "east": {"rotation": 0.25, "offset": (1.0, 0.0)},
    "south": {"rotation": 0.5, "offset": (0.0, 1.0)},
    "west": {"rotation": 0.75, "offset": (-1.0, 0.0)},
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
        expected_icon = f"__pylights__/graphics/icons/floodlight-{tier}.png"
        icon_path = Path(__file__).resolve().parents[1] / "graphics" / "icons" / f"floodlight-{tier}.png"

        assert icon_path.is_file(), f"Missing icon asset: {icon_path}"
        assert item_name in items, f"Missing item: {item_name}"
        assert item_name in recipes, f"Missing recipe: {item_name}"
        assert items[item_name]["place_result"] == f"{item_name}-north"
        assert items[item_name]["icon"] == expected_icon
        assert int(items[item_name]["icon_size"]) == ICON_SIZE
        assert recipes[item_name]["icon"] == expected_icon
        assert int(recipes[item_name]["icon_size"]) == ICON_SIZE

        for direction, direction_spec in DIRECTIONS.items():
            entity_name = f"{item_name}-{direction}"
            assert entity_name in lamps, f"Missing lamp prototype: {entity_name}"

            lamp = lamps[entity_name]
            light = lamp["light"]

            assert lamp["icon"] == expected_icon, entity_name
            assert int(lamp["icon_size"]) == ICON_SIZE, entity_name
            assert light["type"] == "oriented", entity_name
            check_light_picture(light["picture"], spec["beam_scale"])
            assert close(light.get("rotation_shift", 0), direction_spec["rotation"])
            assert close(light["size"], 2)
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

    custom_input = data["custom-input"]["pylights-rotate-floodlight"]
    assert custom_input["linked_game_control"] == "rotate"

    control = (Path(__file__).resolve().parents[1] / "control.lua").read_text(
        encoding="utf-8"
    )
    assert 'script.on_event("pylights-rotate-floodlight"' in control
    assert "script.on_event(defines.events.on_tick" not in control
    assert "script.on_nth_tick" not in control

    print(f"PASS: {checked} directional floodlight prototypes.")
    print("PASS: tier-specific 128px icons are assigned to items, recipes, and lamps.")
    print("PASS: all four icon assets exist.")
    print("PASS: tier-specific cone scales and fixed directional light size.")
    print("PASS: linked Rotate control and event-driven handler.")
    print("PASS: no tick polling is registered.")


if __name__ == "__main__":
    check()
