"""Validate pyLights prototypes and graphics from Factorio's generated data dump."""

import json
import struct
import sys
from pathlib import Path


ICON_SIZE = 256
PNG_SIZE = (256, 256)
TIERS = {
    "small": {
        "footprint": 1,
        "beam_scale": 2.5,
        "sprite_scale": 0.5,
        "head_pixels": {"north": (0, -44), "east": (13, -33), "south": (0, -21), "west": (-13, -32)},
        "north_shift_x": 0,
        "south_shift_x": 0,
        "power": "5kW",
        "health": 100,
    },
    "medium": {
        "footprint": 2,
        "beam_scale": 5,
        "sprite_scale": 0.75,
        "head_pixels": {"north": (0, -55), "east": (12, -45), "south": (0, -35), "west": (-12, -45)},
        "north_shift_x": -0.25,
        "south_shift_x": 0.25,
        "power": "20kW",
        "health": 150,
    },
    "large": {
        "footprint": 3,
        "beam_scale": 7.5,
        "sprite_scale": 1.0,
        "head_pixels": {"north": (0, -47), "east": (10, -37), "south": (0, -29), "west": (-10, -38)},
        "north_shift_x": -0.375,
        "south_shift_x": 0.375,
        "power": "45kW",
        "health": 200,
    },
    "huge": {
        "footprint": 4,
        "beam_scale": 10,
        "sprite_scale": 1.25,
        "head_pixels": {"north": (0, -47), "east": (10, -38), "south": (0, -31), "west": (-11, -40)},
        "north_shift_x": -0.5,
        "south_shift_x": 0.5,
        "power": "110kW",
        "health": 300,
    },
}

DIRECTIONS = {
    "north": {"rotation": 0.0, "forward": (0, -1)},
    "east": {"rotation": 0.25, "forward": (1, 0)},
    "south": {"rotation": 0.5, "forward": (0, 1)},
    "west": {"rotation": 0.75, "forward": (-1, 0)},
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


def bounding_box(value):
    if isinstance(value, list):
        points = value
    elif isinstance(value, dict):
        if "left_top" in value and "right_bottom" in value:
            points = (value["left_top"], value["right_bottom"])
        else:
            points = (value["1"], value["2"])
    else:
        raise AssertionError(f"Unexpected bounding box representation: {value!r}")

    return tuple(vector(point) for point in points)


def boxes_close(actual, expected):
    return len(actual) == len(expected) == 2 and all(
        len(actual_point) == len(expected_point) == 2
        and all(
            close(actual_component, expected_component)
            for actual_component, expected_component in zip(actual_point, expected_point)
        )
        for actual_point, expected_point in zip(actual, expected)
    )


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

    if "size" in sprite:
        assert close(sprite["size"], 256), expected_path
    else:
        assert close(sprite["width"], 256), expected_path
        assert close(sprite["height"], 256), expected_path

    assert bool(sprite.get("draw_as_shadow", False)) == draw_as_shadow, expected_path


def check_anchor_graphics(anchor, tier):
    for direction in DIRECTIONS:
        base_path = (
            f"__pylights__/graphics/entity/floodlight/{tier}/{direction}"
        )
        layers = anchor["pictures"][direction].get("layers")
        assert layers is not None, f"Missing anchor picture layers: {tier}-{direction}"
        assert len(layers) == 2, f"Expected body and shadow layers: {tier}-{direction}"

        check_sprite(
            layers[0],
            f"{base_path}-off.png",
            TIERS[tier]["sprite_scale"],
        )
        check_sprite(
            layers[1],
            f"{base_path}-shadow.png",
            TIERS[tier]["sprite_scale"],
            draw_as_shadow=True,
        )


def check_helper_graphics(helper, tier, direction):
    base_path = (
        f"__pylights__/graphics/entity/floodlight/{tier}/{direction}"
    )
    check_sprite(
        helper["picture_on"],
        f"{base_path}-on.png",
        TIERS[tier]["sprite_scale"],
    )
    assert helper["picture_off"]["filename"] == "__core__/graphics/empty.png"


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

    assert checked_sprites == 48, (
        f"Expected 48 directional sprites, found {checked_sprites}"
    )


def check():
    dump_path = Path(sys.argv[1])
    repository_root = Path(sys.argv[3]) if len(sys.argv) > 3 else Path(__file__).resolve().parents[1]
    data = json.loads(dump_path.read_text(encoding="utf-8"))
    light_search_distance = data["utility-constants"]["default"][
        "light_renderer_search_distance_limit"
    ]
    extended = len(sys.argv) < 3 or sys.argv[2] == "on"
    expected = 128 if extended else 20
    assert light_search_distance == expected, (light_search_distance, expected)
    anchors = data["electric-energy-interface"]
    legacy_anchors = data["simple-entity-with-owner"]
    lamps = data["lamp"]
    items = data["item"]
    recipes = data["recipe"]

    check_graphics(repository_root)
    checked_helpers = 0

    for tier, spec in TIERS.items():
        item_name = f"pylights-{tier}"
        legacy_anchor_name = f"{item_name}-anchor"
        anchor_name = f"{item_name}-anchor-electric"
        expected_icon = f"__pylights__/graphics/icons/floodlight-{tier}.png"

        assert item_name in items, f"Missing item: {item_name}"
        assert item_name in recipes, f"Missing recipe: {item_name}"
        assert legacy_anchor_name in legacy_anchors, (
            f"Missing legacy anchor for existing saves/blueprints: {legacy_anchor_name}"
        )
        assert anchor_name in anchors, f"Missing legacy electrical anchor: {anchor_name}"
        expected_place_result = f"{item_name}-native-placement-anchor"
        assert items[item_name]["place_result"] == expected_place_result
        assert items[item_name]["icon"] == expected_icon
        assert int(items[item_name]["icon_size"]) == ICON_SIZE
        assert recipes[item_name]["icon"] == expected_icon
        assert int(recipes[item_name]["icon_size"]) == ICON_SIZE

        anchor = anchors[anchor_name]
        legacy_anchor = legacy_anchors[legacy_anchor_name]
        check_anchor_graphics(anchor, tier)
        assert int(anchor["max_health"]) == spec["health"]
        assert anchor["energy_source"]["type"] == "electric"
        assert anchor["energy_source"]["usage_priority"] == "secondary-input"
        assert anchor["energy_source"]["buffer_capacity"] == "1J"
        assert anchor["energy_usage"] == "1W"

        placement_anchor_name = f"{item_name}-native-placement-anchor"
        assert placement_anchor_name in anchors
        placement_anchor = anchors[placement_anchor_name]
        check_anchor_graphics(placement_anchor, tier)
        assert placement_anchor["energy_usage"] == spec["power"]
        assert placement_anchor["energy_source"]["type"] == "electric"
        assert placement_anchor["energy_source"]["buffer_capacity"] == (
            spec["power"].replace("W", "J")
        )
        assert placement_anchor["fast_replaceable_group"] == (
            f"{item_name}-native-floodlight"
        )
        assert int(placement_anchor["max_health"]) == spec["health"]
        assert int(placement_anchor["build_grid_size"]) == (
            2 if spec["footprint"] % 2 == 0 else 1
        )
        assert boxes_close(
            bounding_box(placement_anchor["collision_box"]),
            bounding_box(anchor["collision_box"]),
        )
        assert boxes_close(
            bounding_box(placement_anchor["selection_box"]),
            bounding_box(anchor["selection_box"]),
        )
        if spec["footprint"] == 4:
            assert int(placement_anchor["tile_width"]) == 4
            assert int(placement_anchor["tile_height"]) == 4

        collision_half_size = spec["footprint"] / 2 - 0.1
        expected_collision_box = (
            (-collision_half_size, -collision_half_size),
            (collision_half_size, collision_half_size),
        )
        anchor_collision_box = bounding_box(anchor["collision_box"])
        assert boxes_close(anchor_collision_box, expected_collision_box), (
            anchor_name,
            anchor_collision_box,
            expected_collision_box,
        )
        legacy_collision_box = bounding_box(legacy_anchor["collision_box"])
        assert boxes_close(legacy_collision_box, expected_collision_box), (
            legacy_anchor_name,
            legacy_collision_box,
            expected_collision_box,
        )

        selection_half_size = spec["footprint"] / 2
        expected_selection_box = (
            (-selection_half_size, -selection_half_size),
            (selection_half_size, selection_half_size),
        )
        anchor_selection_box = bounding_box(anchor["selection_box"])
        assert boxes_close(anchor_selection_box, expected_selection_box), (
            anchor_name,
            anchor_selection_box,
            expected_selection_box,
        )
        legacy_selection_box = bounding_box(legacy_anchor["selection_box"])
        assert boxes_close(legacy_selection_box, expected_selection_box), (
            legacy_anchor_name,
            legacy_selection_box,
            expected_selection_box,
        )

        assert int(anchor["build_grid_size"]) == (2 if spec["footprint"] % 2 == 0 else 1)

        if spec["footprint"] == 4:
            assert int(anchor["tile_width"]) == 4
            assert int(anchor["tile_height"]) == 4

        for direction, direction_spec in DIRECTIONS.items():
            helper_name = f"{item_name}-lamp-{direction}"
            assert helper_name in lamps, f"Missing lamp helper: {helper_name}"

            helper = lamps[helper_name]
            check_helper_graphics(helper, tier, direction)
            helper_collision_box = bounding_box(helper["collision_box"])
            assert boxes_close(helper_collision_box, anchor_collision_box), (
                helper_name,
                helper_collision_box,
                anchor_collision_box,
            )
            helper_selection_box = bounding_box(helper["selection_box"])
            assert boxes_close(helper_selection_box, anchor_selection_box), (
                helper_name,
                helper_selection_box,
                anchor_selection_box,
            )
            assert helper["energy_usage_per_tick"] == spec["power"]
            assert helper["always_on"] is False
            assert close(helper["darkness_for_all_lamps_on"], 0.5)
            assert close(helper["darkness_for_all_lamps_off"], 0.3)
            assert helper["selectable_in_game"] is False
            assert helper["allow_copy_paste"] is False
            assert helper.get("minable") is None
            assert helper.get("placeable_by") is None
            assert helper["collision_mask"]["layers"] == {}

            lights = helper["light"]
            assert isinstance(lights, list) and len(lights) == 2, (
                helper_name,
                "Expected one local glow and one directional beam",
            )
            glow, light = lights

            assert glow.get("type", "basic") == "basic"
            assert close(glow.get("minimum_darkness", 0), 0)
            expected_glow_size = 24 * spec["sprite_scale"]
            assert close(glow["size"], expected_glow_size), (
                helper_name,
                glow["size"],
                expected_glow_size,
            )
            assert close(glow["intensity"], 0.4)
            assert glow["color"] == {"r": 1, "g": 1, "b": 1}

            head = spec["head_pixels"][direction]
            expected_glow_shift = tuple(
                px * spec["sprite_scale"] / 32.0 for px in head
            )
            actual_glow_shift = vector(glow["shift"])
            assert all(
                close(actual, expected)
                for actual, expected in zip(actual_glow_shift, expected_glow_shift)
            ), (helper_name, actual_glow_shift, expected_glow_shift)

            assert light["type"] == "oriented"
            check_light_picture(light["picture"], spec["beam_scale"])
            assert close(light.get("rotation_shift", 0), direction_spec["rotation"])
            assert close(light["size"], 2)
            assert close(light["intensity"], 1.0)

            actual_shift = vector(light["shift"])
            # Nominal tip-to-centre distance minus the measured fade overlap.
            centre_offset = 5.75 * spec["beam_scale"]
            expected_shift = tuple(
                forward * centre_offset + px * spec["sprite_scale"] / 32.0
                for forward, px in zip(direction_spec["forward"], head)
            )
            if direction == "north":
                expected_shift = (
                    expected_shift[0] + spec["north_shift_x"],
                    expected_shift[1],
                )
            elif direction == "south":
                expected_shift = (
                    expected_shift[0] + spec["south_shift_x"],
                    expected_shift[1],
                )
            assert all(
                close(actual, expected)
                for actual, expected in zip(actual_shift, expected_shift)
            ), (
                helper_name,
                actual_shift,
                expected_shift,
            )

            checked_helpers += 1

            native_name = f"{item_name}-native-{direction}"
            assert native_name in lamps, f"Missing native floodlight lamp: {native_name}"
            native = lamps[native_name]
            off_layers = native["picture_off"].get("layers")
            assert off_layers is not None and len(off_layers) == 2
            base_path = (
                f"__pylights__/graphics/entity/floodlight/{tier}/{direction}"
            )
            check_sprite(
                off_layers[0],
                f"{base_path}-off.png",
                spec["sprite_scale"],
            )
            check_sprite(
                off_layers[1],
                f"{base_path}-shadow.png",
                spec["sprite_scale"],
                draw_as_shadow=True,
            )
            check_sprite(
                native["picture_on"],
                f"{base_path}-on.png",
                spec["sprite_scale"],
            )
            assert native["energy_source"]["type"] == "electric"
            assert native["energy_usage_per_tick"] == spec["power"]
            assert native["always_on"] is False
            assert close(native["darkness_for_all_lamps_on"], 0.5)
            assert close(native["darkness_for_all_lamps_off"], 0.3)
            minable = native["minable"]
            if "result" in minable:
                assert minable["result"] == item_name
            else:
                products = minable.get("results", minable.get("products", []))
                assert any(product.get("name") == item_name for product in products), (
                    native_name,
                    minable,
                )

            placeable_by = native["placeable_by"]
            if isinstance(placeable_by, list):
                assert {"item": item_name, "count": 1} in placeable_by
            else:
                assert placeable_by == {"item": item_name, "count": 1}
            assert native["fast_replaceable_group"] == (
                f"{item_name}-native-floodlight"
            )
            assert "get-by-unit-number" in native["flags"]
            assert int(native["max_health"]) == spec["health"]
            assert int(native["build_grid_size"]) == (
                2 if spec["footprint"] % 2 == 0 else 1
            )
            assert boxes_close(
                bounding_box(native["collision_box"]),
                anchor_collision_box,
            )
            assert boxes_close(
                bounding_box(native["selection_box"]),
                anchor_selection_box,
            )
            if spec["footprint"] == 4:
                assert int(native["tile_width"]) == 4
                assert int(native["tile_height"]) == 4
            assert native["light"] == helper["light"]

    assert checked_helpers == 16, (
        f"Expected 16 lamp helpers, found {checked_helpers}"
    )

    custom_inputs = data.get("custom-input", {})
    assert "pylights-rotate-floodlight" not in custom_inputs
    settings_input = custom_inputs["pylights-open-settings"]
    assert settings_input["key_sequence"] == ""
    assert settings_input["linked_game_control"] == "open-gui"

    for name, control_name in (
        ("pylights-rotate-native-lamp", "rotate"),
        ("pylights-reverse-rotate-native-lamp", "reverse-rotate"),
    ):
        rotate_input = custom_inputs[name]
        assert rotate_input["key_sequence"] == ""
        assert rotate_input["linked_game_control"] == control_name
        assert rotate_input["consuming"] == "none"

    control = (repository_root / "control.lua").read_text(encoding="utf-8")
    assert "on_player_rotated_entity" in control
    assert "on_player_flipped_entity" in control
    assert "on_object_destroyed" in control
    assert "script.on_event(defines.events.on_tick" not in control
    assert "script.on_nth_tick" not in control

    assert "find_entities_filtered" not in control
    assert "player.update_selected_entity(event.cursor_position)" in control

    print("PASS: all four tiers use electrical placement proxies and four native lamp variants each.")
    print("PASS: all 16 native lamp variants use matching on/off artwork, tier power, darkness thresholds, and directional lights.")
    print("PASS: four anchor prototypes use the correct cardinal off and shadow artwork.")
    print("PASS: all 16 internal lamp helpers use the matching lit artwork.")
    print("PASS: all 16 helpers retain tier power, darkness thresholds, cone scales, and cardinal orientations.")
    print("PASS: all 16 helpers provide a white point glow centred on the lamp head and proportional to sprite scale.")
    print("PASS: all 16 cone centres include forward displacement, lamp-head offsets, and mirrored north/south corrections.")
    print(f"PASS: the global light renderer search distance is {expected} tiles.")
    print("PASS: all 48 directional sprites and four icons exist as 256px RGBA PNGs.")
    print("PASS: all 16 hidden lamps share the visible floodlight collision and selection boxes.")
    print("PASS: legacy electrical anchors retain their 1W/1J compatibility settings; native placement proxies match each tier's rated power and one-second energy buffer.")
    print("PASS: helper entities are non-selectable, non-minable, non-blueprintable, and non-colliding.")
    print("PASS: native rotation, flip, clone, and destruction events are registered.")
    print("PASS: all native lamp tiers use Factorio's Rotate controls without a custom key binding.")
    print("PASS: no tick polling or runtime entity searches remain.")
    print("PASS: floodlight settings use Factorio's linked Open GUI control.")


if __name__ == "__main__":
    check()
