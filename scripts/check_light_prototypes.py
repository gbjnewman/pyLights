"""Validate pyLights prototypes and graphics from Factorio's generated data dump."""

import json
import struct
import sys
from pathlib import Path


ICON_SIZE = 256
PNG_SIZE = (256, 256)
TIERS = {
    "small": {"footprint": 1, "beam_scale": 2.5, "sprite_scale": 0.5},
    "medium": {"footprint": 2, "beam_scale": 5, "sprite_scale": 0.75},
    "large": {"footprint": 3, "beam_scale": 7.5, "sprite_scale": 1.0},
    "huge": {"footprint": 4, "beam_scale": 10, "sprite_scale": 1.25},
}

DIRECTIONS = {
    "north": {"rotation": 0.0, "offset": (0.0, -1.0)},
    "east": {"rotation": 0.25, "offset": (1.0, 0.0)},
    "south": {"rotation": 0.5, "offset": (0.0, 1.0)},
    "west": {"rotation": 0.75, "offset": (-1.0, 0.0)},
}

GRAPHIC_STATES = ("off", "on", "shadow")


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


def png_info(path):
    content = path.read_bytes()
    assert content[:8] == bytes([137, 80, 78, 71, 13, 10, 26, 10]), (
        f"Invalid PNG: {path}"
    )
    assert content[12:16] == b"IHDR", f"Missing PNG IHDR: {path}"
    width, height = struct.unpack(">II", content[16:24])
    return width, height, content[24], content[25]


def check_png(path):
    width, height, bit_depth, color_type = png_info(path)
    assert (width, height) == PNG_SIZE, (
        f"Unexpected PNG dimensions for {path}: {(width, height)}"
    )
    assert bit_depth == 8, f"Unexpected PNG bit depth for {path}: {bit_depth}"
    assert color_type == 6, (
        f"Expected 8-bit RGBA PNG for {path}; color type is {color_type}"
    )


def check_light_picture(picture, expected_scale):
    assert picture["filename"] == "__core__/graphics/light-cone.png"
    assert close(picture["scale"], expected_scale)

    # Factorio's data dump canonicalizes some square sprites to one size field.
    if "size" in picture:
        assert close(picture["size"], 200)
    else:
        assert close(picture["width"], 200)
        assert close(picture["height"], 200)


def check_sprite(sprite, expected_path, expected_scale, draw_as_shadow=False):
    assert sprite["filename"] == expected_path, (
        f"Unexpected sprite path: {sprite['filename']} (expected {expected_path})"
    )
    assert close(sprite["scale"], expected_scale), (
        f"Unexpected sprite scale for {expected_path}: {sprite['scale']}"
    )

    # Factorio's data dump may represent square dimensions with one size field.
    if "size" in sprite:
        assert close(sprite["size"], 256), expected_path
    else:
        assert close(sprite["width"], 256), expected_path
        assert close(sprite["height"], 256), expected_path

    assert bool(sprite.get("draw_as_shadow", False)) == draw_as_shadow, expected_path


def check_lamp_graphics(lamp, tier, direction):
    base_path = (
        f"__pylights__/graphics/entity/floodlight/{tier}/{direction}"
    )
    scale = TIERS[tier]["sprite_scale"]
    off_layers = lamp["picture_off"].get("layers")

    assert off_layers is not None, f"Missing picture_off layers: {tier}-{direction}"
    assert len(off_layers) == 2, f"Expected body and shadow layers: {tier}-{direction}"

    check_sprite(
        off_layers[0],
        f"{base_path}-off.png",
        scale,
    )
    check_sprite(
        off_layers[1],
        f"{base_path}-shadow.png",
        scale,
        draw_as_shadow=True,
    )
    check_sprite(
        lamp["picture_on"],
        f"{base_path}-on.png",
        scale,
    )


def check_graphics(repository_root):
    checked_sprites = 0

    for tier in TIERS:
        icon_path = repository_root / "graphics" / "icons" / f"floodlight-{tier}.png"
        assert icon_path.is_file(), f"Missing icon asset: {icon_path}"
        check_png(icon_path)

        for direction in DIRECTIONS:
            for state in GRAPHIC_STATES:
                sprite_path = (
                    repository_root
                    / "graphics"
                    / "entity"
                    / "floodlight"
                    / tier
                    / f"{direction}-{state}.png"
                )
                assert sprite_path.is_file(), f"Missing directional sprite: {sprite_path}"
                check_png(sprite_path)
                checked_sprites += 1

    assert checked_sprites == 48, f"Expected 48 directional sprites, found {checked_sprites}"


def check():
    dump_path = Path(sys.argv[1])
    repository_root = Path(__file__).resolve().parents[1]
    data = json.loads(dump_path.read_text(encoding="utf-8"))
    lamps = data["lamp"]
    items = data["item"]
    recipes = data["recipe"]

    check_graphics(repository_root)

    checked = 0

    for tier, spec in TIERS.items():
        item_name = f"pylights-{tier}"
        expected_icon = f"__pylights__/graphics/icons/floodlight-{tier}.png"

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

            check_lamp_graphics(lamp, tier, direction)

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

    control = (repository_root / "control.lua").read_text(encoding="utf-8")
    assert 'script.on_event("pylights-rotate-floodlight"' in control
    assert "script.on_event(defines.events.on_tick" not in control
    assert "script.on_nth_tick" not in control

    print(f"PASS: {checked} directional floodlight prototypes.")
    print("PASS: all four 256px RGBA icon assets exist.")
    print("PASS: all 48 directional 256px RGBA sprite assets exist.")
    print("PASS: all 16 prototypes use their matching off, on, and shadow sprites.")
    print("PASS: tier-specific sprite scales, cone scales, and fixed directional light size.")
    print("PASS: linked Rotate control and event-driven handler.")
    print("PASS: no tick polling is registered.")


if __name__ == "__main__":
    check()
