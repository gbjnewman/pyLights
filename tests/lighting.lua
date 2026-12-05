local tests = {}

local tiers = {"small", "medium", "large", "huge"}
local footprints = {small = 1, medium = 2, large = 3, huge = 4}
local power_watts = {small = 5000, medium = 20000, large = 45000, huge = 110000}
local directions = {
  {name = "north", value = defines.direction.north},
  {name = "east", value = defines.direction.east},
  {name = "south", value = defines.direction.south},
  {name = "west", value = defines.direction.west}
}

local function create_chunks(surface, position)
  surface.request_to_generate_chunks(position, 1)
  surface.force_generate_chunk_requests()
end

local function find_anchor(surface, position, tier)
  local names = {
    "pylights-" .. tier .. "-anchor-electric",
    "pylights-" .. tier .. "-anchor"
  }
  table.insert(names, "pylights-" .. tier .. "-native-placement-anchor")

  local found = surface.find_entities_filtered({
    area = {
      {position[1] - 4, position[2] - 4},
      {position[1] + 4, position[2] + 4}
    },
    name = names
  })

  return found[1]
end

local function count_helpers(surface, position, tier)
  local names = {}

  for _, direction in ipairs(directions) do
    table.insert(names, "pylights-" .. tier .. "-lamp-" .. direction.name)
  end

  return #surface.find_entities_filtered({
    area = {
      {position[1] - 4, position[2] - 4},
      {position[1] + 4, position[2] + 4}
    },
    name = names
  })
end

local function get_helper(anchor)
  local record = storage.pylights.anchors[anchor.unit_number]
  assert(record, "The anchor has no storage record")
  assert(record.helper and record.helper.valid, "The anchor has no valid lamp helper")

  return record.helper
end

local function clear_undo_stack(player)
  local undo_stack = player.undo_redo_stack

  while undo_stack.get_undo_item_count() > 0 do
    undo_stack.remove_undo_item(1)
  end
end

local function assert_helper(anchor, tier)
  local direction

  for _, candidate in ipairs(directions) do
    if candidate.value == anchor.direction then
      direction = candidate.name
      break
    end
  end

  assert(direction, "The anchor has an unsupported direction")

  local helper = get_helper(anchor)
  local expected_name = "pylights-" .. tier .. "-lamp-" .. direction

  assert(helper.name == expected_name,
    "Expected " .. expected_name .. ", found " .. helper.name)
  assert(helper.position.x == anchor.position.x
    and helper.position.y == anchor.position.y,
    "The helper is not positioned at its anchor")
  assert(helper.surface == anchor.surface, "The helper surface differs from its anchor")
  assert(helper.force == anchor.force, "The helper force differs from its anchor")
  assert(helper.quality.name == anchor.quality.name,
    "The helper quality differs from its anchor")
  assert(helper.mirroring == anchor.mirroring,
    "The helper mirroring differs from its anchor")
  assert(not helper.destructible, "The helper can be damaged independently")

  return helper
end

local function find_native_lamp(surface, position, tier)
  local names = {}

  for _, direction in ipairs(directions) do
    table.insert(names, "pylights-" .. tier .. "-native-" .. direction.name)
  end

  local found = surface.find_entities_filtered({
    area = {
      {position[1] - 4, position[2] - 4},
      {position[1] + 4, position[2] + 4}
    },
    name = names
  })

  return found[1]
end

local function build_native_lamp(player, surface, tier, direction, position)
  local item_name = "pylights-" .. tier
  local recipe = player.force.recipes[item_name]

  if recipe then
    recipe.enabled = true
  end

  create_chunks(surface, position)
  player.cursor_stack.clear()
  assert(player.cursor_stack.set_stack({name = item_name, count = 1}),
    "Could not put " .. item_name .. " in the cursor")
  assert(player.can_build_from_cursor({
    position = position,
    direction = direction
  }), "Could not place the native " .. tier .. " floodlight")

  player.build_from_cursor({
    position = position,
    direction = direction
  })

  local lamp = assert(find_native_lamp(surface, position, tier),
    "The placement proxy was not replaced by a native " .. tier .. " lamp")
  assert(lamp.type == "lamp",
    "The placed " .. tier .. " floodlight is not a native lamp")
  assert(not lamp.supports_direction,
    "Factorio unexpectedly reports native lamps as direction-supporting")

  local expected_direction
  for _, candidate in ipairs(directions) do
    if candidate.value == direction then
      expected_direction = candidate.name
      break
    end
  end
  assert(lamp.name == item_name .. "-native-" .. expected_direction,
    "The native " .. tier .. " lamp did not retain its placement direction")
  assert(not find_anchor(surface, position, tier),
    "The temporary placement anchor remained after native lamp placement")
  assert(count_helpers(surface, position, tier) == 0,
    "Native " .. tier .. " placement created a hidden lamp helper")

  return lamp
end

local function build_anchor(player, surface, tier, direction, position)
  create_chunks(surface, position)

  -- Exercise the legacy anchor/helper lifecycle independently of the new
  -- native-lamp placement path, as existing saves still contain these entities.
  local anchor = assert(surface.create_entity({
    name = "pylights-" .. tier .. "-anchor-electric",
    position = position,
    direction = direction,
    force = player.force
  }), "Could not create the legacy " .. tier .. " anchor")
  script.raise_script_built({entity = anchor})

  assert(anchor.supports_direction,
    "The legacy " .. tier .. " anchor does not support native direction")
  assert(anchor.direction == direction,
    "The legacy " .. tier .. " anchor did not retain its placement direction")

  return anchor
end

local function invoke_handler(event_id, event)
  local handler = assert(script.get_event_handler(event_id),
    "Missing event handler for " .. tostring(event_id))
  handler(event)
end


local function test_event_filters()
  local filtered_events = {
    defines.events.on_built_entity,
    defines.events.on_robot_built_entity,
    defines.events.on_space_platform_built_entity,
    defines.events.script_raised_built,
    defines.events.script_raised_revive,
    defines.events.on_entity_cloned,
    defines.events.script_raised_teleported,
    defines.events.on_player_mined_entity,
    defines.events.on_robot_mined_entity,
    defines.events.on_space_platform_mined_entity,
    defines.events.on_entity_died,
    defines.events.script_raised_destroy
  }

  for _, event_id in ipairs(filtered_events) do
    local filters = assert(script.get_event_filter(event_id),
      "Missing entity-name filters for event " .. tostring(event_id))
    local names = {}

    for _, filter in ipairs(filters) do
      assert(filter.filter == "name",
        "Unexpected filter type for event " .. tostring(event_id))
      names[filter.name] = true
    end

    for _, tier in ipairs(tiers) do
      local item_name = "pylights-" .. tier
      local expected_names = {
        item_name .. "-anchor",
        item_name .. "-anchor-electric"
      }
      table.insert(expected_names, item_name .. "-native-placement-anchor")

      for _, anchor_name in ipairs(expected_names) do
        assert(names[anchor_name],
          "Event filter is missing " .. anchor_name)
      end
    end
  end
end

local function test_prototypes()
  local settings_input = assert(prototypes.custom_input["pylights-open-settings"],
    "Missing floodlight settings click input")

  assert(settings_input.key_sequence == "",
    "Floodlight settings define a separate mouse or keyboard binding")
  assert(settings_input.linked_game_control == "open-gui",
    "Floodlight settings are not linked to Factorio's Open GUI control")
  assert(settings_input.action == "lua",
    "Floodlight settings input does not raise a Lua event")
  assert(settings_input.consuming == "none",
    "Floodlight settings input blocks the normal Open GUI action")

  for name, linked_control in pairs({
    ["pylights-rotate-native-lamp"] = "rotate",
    ["pylights-reverse-rotate-native-lamp"] = "reverse-rotate"
  }) do
    local input = assert(prototypes.custom_input[name],
      "Missing native lamp rotation input " .. name)
    assert(input.key_sequence == "",
      "Native lamp rotation defines a separate key binding")
    assert(input.linked_game_control == linked_control,
      "Native lamp rotation is not linked to Factorio's normal control")
    assert(input.consuming == "none",
      "Native lamp rotation blocks the normal game control")
  end

  for _, tier in ipairs(tiers) do
    local item_name = "pylights-" .. tier
    local legacy_anchor_name = item_name .. "-anchor"
    local anchor_name = item_name .. "-anchor-electric"
    local item = assert(prototypes.item[item_name], "Missing player item " .. item_name)
    local legacy_anchor = assert(prototypes.entity[legacy_anchor_name],
      "Missing legacy anchor prototype " .. legacy_anchor_name)
    local anchor = assert(prototypes.entity[anchor_name],
      "Missing electrical anchor prototype " .. anchor_name)

    local expected_place_result = item_name .. "-native-placement-anchor"
    assert(item.place_result.name == expected_place_result,
      "The item has the wrong placement prototype")
    assert(legacy_anchor.type == "simple-entity-with-owner",
      "The legacy anchor prototype changed type")
    assert(anchor.type == "electric-energy-interface",
      "The visible placement anchor is not an electric energy interface")
    assert(math.abs(anchor.get_max_energy_usage() - 1 / 60) < 0.01,
      "The legacy electrical anchor compatibility demand changed")

    local placement_anchor = assert(
      prototypes.entity[item_name .. "-native-placement-anchor"],
      "Missing native " .. tier .. " placement proxy"
    )
    assert(placement_anchor.type == "electric-energy-interface")
    assert(math.abs(placement_anchor.get_max_energy_usage() - power_watts[tier] / 60) < 0.01,
      "The native " .. tier .. " placement proxy has the wrong power demand")
    assert(placement_anchor.electric_energy_source_prototype ~= nil,
      "The native " .. tier .. " placement proxy has no electric energy source")
    assert(math.abs(placement_anchor.electric_energy_source_prototype.buffer_capacity
      - power_watts[tier]) < 0.01,
      "The native " .. tier .. " placement proxy buffer is not one second of rated power")
    assert(placement_anchor.fast_replaceable_group == item_name .. "-native-floodlight")

    for _, direction in ipairs(directions) do
      local native_name = item_name .. "-native-" .. direction.name
      local native_lamp = assert(prototypes.entity[native_name],
        "Missing native " .. tier .. " lamp variant " .. native_name)
      assert(native_lamp.type == "lamp")
      assert(not native_lamp.supports_direction,
        "Native " .. tier .. " lamp unexpectedly supports engine rotation")
      assert(math.abs(native_lamp.get_max_energy_usage() - power_watts[tier] / 60) < 0.01,
        "Native " .. tier .. " lamp has the wrong power demand")
      assert(math.abs(native_lamp.darkness_for_all_lamps_on - 0.5) < 0.001)
      assert(math.abs(native_lamp.darkness_for_all_lamps_off - 0.3) < 0.001)
      assert(native_lamp.fast_replaceable_group == item_name .. "-native-floodlight")
    end

    for _, direction in ipairs(directions) do
      local helper_name = item_name .. "-lamp-" .. direction.name
      local helper_prototype = assert(prototypes.entity[helper_name],
        "Missing helper prototype " .. helper_name)

      assert(helper_prototype.type == "lamp",
        "The helper is not a native lamp")
      assert(not helper_prototype.selectable_in_game,
        "The helper is selectable")
      assert(not helper_prototype.allow_copy_paste,
        "The helper allows copy/paste")
      assert(not helper_prototype.mineable_properties.minable,
        "The helper is minable")
      assert(not helper_prototype.items_to_place_this
        or #helper_prototype.items_to_place_this == 0,
        "The helper has a player-facing placement item")
      assert(next(helper_prototype.collision_mask.layers) == nil,
        "The helper has a collision mask")
    end
  end
end

local function test_placement_proxy_runtime_buffers(surface, force)
  for index, tier in ipairs(tiers) do
    local position = {x = 256 + (index - 1) * 8, y = 256}
    create_chunks(surface, position)

    local proxy = assert(surface.create_entity({
      name = "pylights-" .. tier .. "-native-placement-anchor",
      position = position,
      force = force
    }), "Could not create the " .. tier .. " placement proxy for buffer testing")

    assert(math.abs(proxy.electric_buffer_size - power_watts[tier]) < 0.01,
      "The runtime " .. tier .. " placement proxy has the wrong energy buffer")
    proxy.destroy()
  end
end

local function create_partial_power_coverage_cases(surface, force)
  local pole_prototype = assert(prototypes.entity["small-electric-pole"],
    "The base small electric pole prototype is missing")
  local supply_area_distance = pole_prototype.get_supply_area_distance()
  assert(supply_area_distance and supply_area_distance > 0,
    "Could not read the small electric pole supply area")

  -- Keep solar panels producing while the headless network checks run.
  surface.daytime = 0.5

  local cases = {}

  for index, tier in ipairs(tiers) do
    local pole_position = {
      x = 16 + (index - 1) * 32,
      y = 224
    }
    create_chunks(surface, {pole_position.x, pole_position.y})

    local pole = assert(surface.create_entity({
      name = "small-electric-pole",
      position = pole_position,
      force = force
    }), "Could not create the test electric pole for " .. tier)

    -- This gives the pole's network a real power producer. The panel footprint
    -- overlaps the pole supply area without colliding with the pole itself.
    local solar_panel = assert(surface.create_entity({
      name = "solar-panel",
      position = {pole.position.x, pole.position.y + 2},
      force = force
    }), "Could not create the test solar panel for " .. tier)

    local collision_half_size = footprints[tier] / 2 - 0.1
    local anchor_position = {
      x = pole.position.x + supply_area_distance + collision_half_size - 0.2,
      y = pole.position.y
    }
    local anchor = assert(surface.create_entity({
      name = "pylights-" .. tier .. "-anchor-electric",
      position = anchor_position,
      force = force,
      snap_to_grid = false
    }), "Could not create the partial-coverage " .. tier .. " floodlight")

    script.raise_script_built({entity = anchor})
    assert(anchor.power_usage == 0,
      "The visible placement-preview interface still consumes power after construction")
    local helper = get_helper(anchor)
    local centre_distance = math.abs(helper.position.x - pole.position.x)

    assert(centre_distance > supply_area_distance,
      "The " .. tier .. " power test does not put the hidden lamp centre outside pole coverage (centre distance "
        .. tostring(centre_distance) .. ", supply distance " .. tostring(supply_area_distance) .. ")")
    assert(centre_distance - collision_half_size < supply_area_distance,
      "The " .. tier .. " power test does not overlap the floodlight footprint with pole coverage")

    table.insert(cases, {
      tier = tier,
      pole = pole,
      solar_panel = solar_panel,
      anchor = anchor,
      helper = helper
    })
  end

  -- Every native tier must connect when only its footprint, rather than its
  -- centre, overlaps the pole supply area.
  for index, tier in ipairs(tiers) do
    local native_pole_position = {x = 160 + (index - 1) * 32, y = 224}
    create_chunks(surface, {native_pole_position.x, native_pole_position.y})
    local native_pole = assert(surface.create_entity({
      name = "small-electric-pole",
      position = native_pole_position,
      force = force
    }), "Could not create the native " .. tier .. " test pole")
    local native_solar_panel = assert(surface.create_entity({
      name = "solar-panel",
      position = {native_pole.position.x, native_pole.position.y + 2},
      force = force
    }), "Could not create the native " .. tier .. " test solar panel")
    local native_collision_half_size = footprints[tier] / 2 - 0.1
    local native_lamp_position = {
      x = native_pole.position.x + supply_area_distance + native_collision_half_size - 0.2,
      y = native_pole.position.y
    }
    local native_lamp = assert(surface.create_entity({
      name = "pylights-" .. tier .. "-native-north",
      position = native_lamp_position,
      force = force,
      snap_to_grid = false
    }), "Could not create the native " .. tier .. " lamp for partial-coverage testing")
    native_lamp.always_on = true
    assert(math.abs(native_lamp.position.x - native_pole.position.x) > supply_area_distance,
      "The native " .. tier .. " lamp centre is not outside pole coverage")
    assert(math.abs(native_lamp.position.x - native_pole.position.x)
      - native_collision_half_size < supply_area_distance,
      "The native " .. tier .. " lamp footprint does not overlap pole coverage")

    cases["native_" .. tier] = {
      tier = tier,
      pole = native_pole,
      solar_panel = native_solar_panel,
      lamp = native_lamp
    }
  end

  return cases
end

local function test_research(migrate_floodlight_research)
  local force = game.forces["pylights-research-test"]
    or game.create_force("pylights-research-test")
  local function assert_unlocked(highest)
    for index, tier in ipairs(tiers) do
      local unlocked = index <= highest
      assert(force.technologies["pylights-floodlighting-" .. index].researched == unlocked,
        "Unexpected floodlighting research state for " .. tier)
      assert(force.recipes["pylights-" .. tier].enabled == unlocked,
        "Unexpected floodlight recipe state for " .. tier)
    end
  end

  assert_unlocked(0)
  force.technologies["electric-energy-distribution-1"].researched = true
  assert_unlocked(0)

  -- Installing pyLights for the first time must not grant lighting research.
  migrate_floodlight_research({mod_changes = {pylights = {new_version = "0.1.15"}}}, {force})
  assert_unlocked(0)

  local upgrade = {mod_changes = {pylights = {old_version = "0.1.14", new_version = "0.1.15"}}}
  migrate_floodlight_research(upgrade, {force})
  assert_unlocked(1)

  -- Standalone used distribution 2 for the three larger lights; full Py
  -- used a separate distribution technology for each tier.
  force.technologies["electric-energy-distribution-2"].researched = true
  migrate_floodlight_research(upgrade, {force})
  local full_py = force.technologies["electric-energy-distribution-3"] ~= nil
  assert_unlocked(full_py and 2 or 4)

  if full_py then
    force.technologies["electric-energy-distribution-4"].researched = true
    migrate_floodlight_research(upgrade, {force})
    assert_unlocked(4)
  end

  -- Idempotent, and later version changes must not grant new research.
  migrate_floodlight_research(upgrade, {force})
  assert_unlocked(4)
  for index = #tiers, 1, -1 do
    force.technologies["pylights-floodlighting-" .. index].researched = false
  end
  migrate_floodlight_research({mod_changes = {pylights = {old_version = "0.1.15", new_version = "0.1.16"}}}, {force})
  assert_unlocked(0)

  -- The new technologies unlock exactly their own recipes.
  for index = 1, #tiers do
    force.technologies["pylights-floodlighting-" .. index].researched = true
    assert_unlocked(index)
  end
end

function tests.run(player, migrate_floodlight_research)
  if player.controller_type ~= defines.controllers.god then
    player.set_controller({type = defines.controllers.god})
  end

  assert(player.cursor_stack,
    "The headless test player has no cursor stack in the god controller")

  test_prototypes()
  test_event_filters()
  test_research(migrate_floodlight_research)

  local surface = game.surfaces["pylights-test"]

  if not surface then
    surface = game.create_surface("pylights-test", {
      autoplace_controls = {},
      width = 0,
      height = 0
    })
  end

  surface.generate_with_lab_tiles = true
  surface.request_to_generate_chunks({0, 0}, 5)
  surface.force_generate_chunk_requests()
  assert(player.teleport({0, 0}, surface),
    "Could not move the test player to the empty test surface")

  test_placement_proxy_runtime_buffers(surface, player.force)

  local power_coverage_cases =
    create_partial_power_coverage_cases(surface, player.force)

  -- Every tier is placed as a single native lamp in all four directions.
  -- This exercises the placement proxy, footprint, direction variants and power demand.
  local native_lamp_cases = {}
  for tier_index, tier in ipairs(tiers) do
    native_lamp_cases[tier] = {}

    for direction_index, direction in ipairs(directions) do
      local position = {
        112 + (direction_index - 1) * 16,
        96 + (tier_index - 1) * 16
      }
      local lamp = build_native_lamp(
        player,
        surface,
        tier,
        direction.value,
        position
      )
      assert(math.abs(lamp.prototype.get_max_energy_usage() - power_watts[tier] / 60) < 0.01,
        "The native " .. tier .. " lamp does not report its full power demand")
      native_lamp_cases[tier][direction.name] = {
        lamp = lamp,
        position = position
      }
    end
  end

  -- Verify both linked rotation controls, health preservation, Always on and
  -- the settings GUI for every tier's native lamp.
  player.cursor_stack.clear()
  player.opened = nil
  player.clear_selected_entity()

  for tier_index, tier in ipairs(tiers) do
    local native_lamp = native_lamp_cases[tier].north.lamp
    local native_lamp_position = native_lamp_cases[tier].north.position
    assert(player.is_cursor_empty(),
      "The cursor is not empty before rotating the native " .. tier .. " lamp")
    player.update_selected_entity(native_lamp_position)
    assert(player.selected == native_lamp,
      "The native " .. tier .. " lamp is not selected at its test position")
    native_lamp.health = 42
    native_lamp.always_on = true

    invoke_handler("pylights-rotate-native-lamp", {
      player_index = player.index,
      cursor_position = native_lamp_position
    })
    local native_lamp_east = assert(find_native_lamp(surface, native_lamp_position, tier),
      "Rotating the native " .. tier .. " lamp did not leave a lamp")
    assert(native_lamp_east.name == "pylights-" .. tier .. "-native-east",
      "The normal Rotate control did not change the native " .. tier .. " lamp direction")
    assert(native_lamp_east.health == 42,
      "Native " .. tier .. " lamp rotation did not preserve health")
    assert(native_lamp_east.always_on,
      "Native " .. tier .. " lamp rotation did not preserve Always on")
    assert(not native_lamp.valid,
      "Native " .. tier .. " lamp rotation left the previous directional variant")

    invoke_handler("pylights-reverse-rotate-native-lamp", {
      player_index = player.index,
      cursor_position = native_lamp_position
    })
    local native_lamp_north = assert(find_native_lamp(surface, native_lamp_position, tier),
      "Reverse rotation did not leave a native " .. tier .. " lamp")
    assert(native_lamp_north.name == "pylights-" .. tier .. "-native-north",
      "Reverse Rotate did not restore the previous native " .. tier .. " lamp direction")
    assert(native_lamp_north.always_on,
      "Reverse rotation did not preserve Always on for " .. tier)

    invoke_handler("pylights-open-settings", {
      player_index = player.index,
      cursor_position = native_lamp_position,
      in_gui = false
    })
    local native_settings = assert(player.gui.screen["pylights-settings-frame"],
      "The native " .. tier .. " lamp did not open the settings panel")
    local native_always_on = assert(native_settings["pylights-settings-always-on"],
      "The native " .. tier .. " lamp settings panel has no Always on checkbox")
    native_always_on.state = false
    invoke_handler(defines.events.on_gui_checked_state_changed, {
      element = native_always_on,
      player_index = player.index
    })
    assert(not native_lamp_north.always_on,
      "The native " .. tier .. " lamp GUI did not update Always on")
    player.opened = nil
    native_settings.destroy()

    local native_ghost_position = {176, 96 + (tier_index - 1) * 16}
    local native_ghost = assert(surface.create_entity({
      name = "entity-ghost",
      inner_name = "pylights-" .. tier .. "-native-west",
      inner_type = "lamp",
      position = native_ghost_position,
      force = player.force,
      expires = false
    }), "Could not create a native " .. tier .. " lamp blueprint ghost")
    local _, revived_native_lamp = native_ghost.revive({raise_revive = true})
    assert(revived_native_lamp,
      "The native " .. tier .. " lamp could not be revived from a blueprint ghost")
    assert(revived_native_lamp.name == "pylights-" .. tier .. "-native-west",
      "Blueprint revival changed the native " .. tier .. " lamp direction")
    assert(count_helpers(surface, native_ghost_position, tier) == 0,
      "Blueprint revival created an unnecessary hidden helper for " .. tier)
    revived_native_lamp.destroy()

    assert(count_helpers(surface, native_lamp_position, tier) == 0,
      "Native " .. tier .. " lamp rotation created a hidden helper")
  end

  local build_handler = assert(script.get_event_handler(defines.events.on_built_entity),
    "The player build event handler is not registered")
  local robot_build_handler = assert(script.get_event_handler(defines.events.on_robot_built_entity),
    "The robot build event handler is not registered")
  local platform_build_handler = assert(script.get_event_handler(defines.events.on_space_platform_built_entity),
    "The platform build event handler is not registered")
  local script_build_handler = assert(script.get_event_handler(defines.events.script_raised_built),
    "The script build event handler is not registered")
  local script_revive_handler = assert(script.get_event_handler(defines.events.script_raised_revive),
    "The script revive event handler is not registered")

  assert(build_handler == robot_build_handler
    and build_handler == platform_build_handler
    and build_handler == script_build_handler
    and build_handler == script_revive_handler,
    "Build events do not share the same helper creation handler")

  -- Every tier must place at all four cardinal orientations and rotate natively.
  local index = 0

  for _, tier in ipairs(tiers) do
    for _, placement_direction in ipairs(directions) do
      index = index + 1
      local position = {
        16 + ((index - 1) % 4) * 16,
        16 + math.floor((index - 1) / 4) * 16
      }
      local anchor = build_anchor(
        player,
        surface,
        tier,
        placement_direction.value,
        position
      )

      assert_helper(anchor, tier)
      assert(count_helpers(surface, position, tier) == 1,
        "Placement did not create exactly one helper for " .. tier)

      for rotation_index = 1, 4 do
        assert(anchor.rotate({by_player = player}),
          "The " .. tier .. " anchor refused native rotation")
        assert_helper(anchor, tier)
        assert(count_helpers(surface, position, tier) == 1,
          "Rotation created duplicate helpers for " .. tier)

        if tier == "medium"
          and placement_direction.value == defines.direction.north
          and rotation_index == 1 then
          local rotation_actions = player.undo_redo_stack.get_undo_item(1)
          assert(#rotation_actions == 3,
            "Helper replacement was not grouped with rotation undo")
        end
      end

      -- A simple entity may or may not support flipping. If it does, the
      -- helper must receive the same mirrored state.
      local flipped = anchor.flip({horizontal = true, by_player = player})

      if index == 1 then
        log("pyLights anchor flip supported: " .. tostring(flipped))
      end

      if flipped then
        assert_helper(anchor, tier)
        assert(count_helpers(surface, position, tier) == 1,
          "Flipping created duplicate helpers for " .. tier)
      end

      -- Cloning the visible anchor must create a new tracked helper.
      local clone_position = {position[1], position[2] + 8}
      local clone = assert(anchor.clone({position = clone_position}),
        "Could not clone the " .. tier .. " anchor")
      assert(clone.supports_direction,
        "The cloned " .. tier .. " anchor lost direction support")
      assert_helper(clone, tier)
      assert(count_helpers(surface, clone_position, tier) == 1,
        "Cloning did not create exactly one helper for " .. tier)

      -- A blueprint settings paste may change an existing anchor's orientation.
      -- Exercise helper replacement when no previous undo item is available.
      assert(clone.rotate(), "Could not rotate the cloned anchor for paste testing")
      if index == 1 then
        clear_undo_stack(player)
        assert(player.undo_redo_stack.get_undo_item_count() == 0,
          "The player undo stack was not empty for the settings-paste regression test")
      end
      invoke_handler(defines.events.on_blueprint_settings_pasted, {
        entity = clone,
        player_index = player.index
      })
      assert_helper(clone, tier)

      -- Script-raised teleports must move the helper with the anchor.
      local teleported_position = {
        position[1] + 8,
        position[2] + 8
      }
      assert(clone.teleport(teleported_position, nil, true),
        "Could not teleport the cloned anchor")
      assert_helper(clone, tier)
      assert(count_helpers(surface, teleported_position, tier) == 1,
        "Teleporting the anchor did not move its helper")

      assert(count_helpers(surface, clone_position, tier) == 0,
        "Teleport left a helper at the old position")

      -- Remove the clone and original. The helper must be removed immediately
      -- by script_raised_destroy; the destruction registration then clears storage.
      local clone_unit_number = clone.unit_number
      local clone_registration =
        storage.pylights.anchors[clone_unit_number].registration_number
      clone.destroy({raise_destroy = true})
      assert(count_helpers(surface, teleported_position, tier) == 0,
        "Destroying the cloned anchor left a helper")
      invoke_handler(defines.events.on_object_destroyed, {
        registration_number = clone_registration
      })
      assert(storage.pylights.anchors[clone_unit_number] == nil,
        "The cloned anchor destruction registration was not cleared")

      local anchor_unit_number = anchor.unit_number
      local anchor_registration =
        storage.pylights.anchors[anchor_unit_number].registration_number
      anchor.destroy({raise_destroy = true})
      assert(count_helpers(surface, position, tier) == 0,
        "Destroying the anchor left a helper")
      invoke_handler(defines.events.on_object_destroyed, {
        registration_number = anchor_registration
      })
      assert(storage.pylights.anchors[anchor_unit_number] == nil,
        "The anchor destruction registration was not cleared")
    end
  end

  -- Script-created anchors must be handled when the creating mod raises the
  -- documented script_raised_built event.
  local script_position = {16, 96}
  create_chunks(surface, script_position)
  local scripted_anchor = assert(surface.create_entity({
    name = "pylights-small-anchor-electric",
    position = script_position,
    force = player.force
  }), "Could not create the script-built anchor")
  script.raise_script_built({entity = scripted_anchor})
  assert_helper(scripted_anchor, "small")

  -- The linked Open GUI control must ignore clicks over GUIs.
  player.cursor_stack.clear()
  player.clear_selected_entity()
  local settings_input = prototypes.custom_input["pylights-open-settings"]
  invoke_handler(settings_input.event_id, {
    player_index = player.index,
    cursor_position = scripted_anchor.position,
    in_gui = true
  })
  assert(not player.gui.screen["pylights-settings-frame"],
    "A click over a GUI opened the floodlight settings panel")

  -- A click inside the anchor's normal selection box opens the settings panel.
  invoke_handler(settings_input.event_id, {
    player_index = player.index,
    cursor_position = scripted_anchor.position,
    in_gui = false
  })

  local settings_frame = assert(player.gui.screen["pylights-settings-frame"],
    "Clicking inside the floodlight selection box did not create its settings frame")
  assert(player.opened == settings_frame,
    "The floodlight settings frame was not opened")
  player.opened = nil
  settings_frame.destroy()

  -- Visible sprite overhang outside the selection box is deliberately not clickable.
  local artwork_click_position = {
    x = scripted_anchor.position.x,
    y = scripted_anchor.position.y - 0.75
  }
  player.clear_selected_entity()
  player.update_selected_entity(artwork_click_position)
  assert(player.selected ~= scripted_anchor,
    "The artwork-overhang test point is inside the anchor selection box")
  invoke_handler(settings_input.event_id, {
    player_index = player.index,
    cursor_position = artwork_click_position,
    in_gui = false
  })
  assert(not player.gui.screen["pylights-settings-frame"],
    "Clicking visible artwork outside the selection box opened the settings panel")

  -- Reopen the panel from inside the selection box for the Always on tests.
  player.clear_selected_entity()
  invoke_handler(settings_input.event_id, {
    player_index = player.index,
    cursor_position = scripted_anchor.position,
    in_gui = false
  })
  settings_frame = assert(player.gui.screen["pylights-settings-frame"],
    "Could not reopen the settings panel from inside the selection box")
  assert(player.opened == settings_frame,
    "The reopened floodlight settings frame was not opened")
  local always_on_checkbox = assert(settings_frame["pylights-settings-always-on"],
    "The settings frame has no Always on checkbox")

  always_on_checkbox.state = true
  invoke_handler(defines.events.on_gui_checked_state_changed, {
    element = always_on_checkbox,
    player_index = player.index
  })
  assert(storage.pylights.anchors[scripted_anchor.unit_number].always_on,
    "The Always on setting was not stored on the anchor record")
  assert(get_helper(scripted_anchor).always_on,
    "The Always on setting was not applied to the lamp helper")

  assert(scripted_anchor.rotate({by_player = player}),
    "Could not rotate the anchor during Always on persistence testing")
  assert(get_helper(scripted_anchor).always_on,
    "Rotating the anchor lost its Always on setting")

  always_on_checkbox.state = false
  invoke_handler(defines.events.on_gui_checked_state_changed, {
    element = always_on_checkbox,
    player_index = player.index
  })
  assert(not get_helper(scripted_anchor).always_on,
    "Turning Always on off did not update the lamp helper")

  player.opened = nil
  if settings_frame.valid then
    settings_frame.destroy()
  end

  -- The same callback handles robot and space-platform build event payloads.
  -- Calling the registered handler directly tests its shared behaviour without
  -- constructing a separate robot network or space platform in this scenario.
  local robot_position = {32, 96}
  local robot_anchor = assert(surface.create_entity({
    name = "pylights-medium-anchor-electric",
    position = robot_position,
    force = player.force
  }), "Could not create the robot-built anchor")
  robot_build_handler({entity = robot_anchor})
  assert_helper(robot_anchor, "medium")

  local platform_position = {48, 96}
  local platform_anchor = assert(surface.create_entity({
    name = "pylights-large-anchor-electric",
    position = platform_position,
    force = player.force
  }), "Could not create the platform-built anchor")
  platform_build_handler({entity = platform_anchor})
  assert_helper(platform_anchor, "large")

  -- Reviving a blueprint-style entity ghost must create its helper through
  -- the actual script_raised_revive event.
  local ghost_position = {64, 96}
  local ghost = assert(surface.create_entity({
    name = "entity-ghost",
    inner_name = "pylights-small-anchor-electric",
    inner_type = "electric-energy-interface",
    position = ghost_position,
    direction = defines.direction.west,
    force = player.force,
    expires = false
  }), "Could not create a floodlight entity ghost")
  local overflow, revived_anchor = ghost.revive({raise_revive = true})
  assert(revived_anchor, "Could not revive the floodlight entity ghost")
  assert(revived_anchor.direction == defines.direction.west,
    "The revived blueprint anchor lost its direction")
  assert_helper(revived_anchor, "small")
  assert(count_helpers(surface, ghost_position, "small") == 1,
    "Blueprint ghost revival did not create exactly one helper")

  -- A direct destroy without script_raised_destroy is cleaned by the object
  -- destruction registration. This also checks that rotations did not discard it.
  local scripted_anchor_unit_number = scripted_anchor.unit_number
  local registration =
    storage.pylights.anchors[scripted_anchor_unit_number].registration_number
  scripted_anchor.destroy()
  invoke_handler(defines.events.on_object_destroyed, {
    registration_number = registration
  })
  assert(count_helpers(surface, script_position, "small") == 0,
    "Object-destroyed cleanup left a helper")
  assert(storage.pylights.anchors[scripted_anchor_unit_number] == nil,
    "Object-destroyed cleanup left a stale anchor record")

  -- The player/robot/platform mining and death handlers remove helpers while
  -- the anchor is still valid. Their object-destruction registration remains
  -- intact until the anchor itself is destroyed.
  local removal_events = {
    {defines.events.on_player_mined_entity, player.index},
    {defines.events.on_robot_mined_entity, nil},
    {defines.events.on_space_platform_mined_entity, nil},
    {defines.events.on_entity_died, nil}
  }

  for event_index, removal in ipairs(removal_events) do
    local position = {60 + event_index * 12, 96}
    local anchor_name = event_index == 1
      and "pylights-small-anchor"
      or "pylights-small-anchor-electric"
    local anchor = assert(surface.create_entity({
      name = anchor_name,
      position = position,
      force = player.force
    }), "Could not create an anchor for removal-event testing")
    script.raise_script_built({entity = anchor})
    local helper = get_helper(anchor)
    local registration_number =
      storage.pylights.anchors[anchor.unit_number].registration_number

    if removal[1] == defines.events.on_player_mined_entity then
      -- Reproduce mining cleanup when no previous undo item exists.
      clear_undo_stack(player)
      assert(player.undo_redo_stack.get_undo_item_count() == 0,
        "The player undo stack was not empty for the mining regression test")
    end

    invoke_handler(removal[1], {
      entity = anchor,
      player_index = removal[2]
    })

    assert(not helper.valid, "A removal event did not destroy the helper")
    if removal[1] == defines.events.on_player_mined_entity then
      assert(player.undo_redo_stack.get_undo_item_count() == 0,
        "Removing an internal helper created an independent undo action")
    end
    assert(storage.pylights.anchors[anchor.unit_number],
      "A removal event incorrectly discarded the anchor registration")

    anchor.destroy()
    invoke_handler(defines.events.on_object_destroyed, {
      registration_number = registration_number
    })
  end

  -- Remove all test entities that remain.
  for _, entity in ipairs({
    robot_anchor,
    platform_anchor,
    revived_anchor
  }) do
    if entity and entity.valid then
      local registration_number =
        storage.pylights.anchors[entity.unit_number].registration_number
      entity.destroy({raise_destroy = true})
      invoke_handler(defines.events.on_object_destroyed, {
        registration_number = registration_number
      })
    end
  end

  -- Clone a populated area through the engine, rather than invoking a
  -- synthetic callback. All four anchors and their private lamps are cloned.
  local originals = {}
  local final_registrations = {}

  for index, tier in ipairs(tiers) do
    local position = {16 * index, 128}
    local anchor = build_anchor(player, surface, tier, defines.direction.east, position)
    local helper = assert_helper(anchor, tier)
    local record = storage.pylights.anchors[anchor.unit_number]

    record.always_on = true
    helper.always_on = true

    -- Lethal damage to the hidden lamp must not leave a valid dark anchor.
    local health = helper.health
    helper.damage(1000, game.forces.enemy, "explosion")
    assert(helper.valid and helper.health == health and anchor.valid,
      "Damage destroyed or injured the private " .. tier .. " lamp")
    originals[index] = anchor
  end

  surface.clone_area({
    source_area = {{8, 120}, {72, 136}},
    destination_area = {{8, 152}, {72, 168}},
    clone_entities = true,
    clone_tiles = false,
    clone_decoratives = false,
    clear_destination_entities = false,
    clear_destination_decoratives = false
  })

  local function remember_registration(anchor)
    local unit = anchor.unit_number
    local registration = storage.pylights.anchors[unit].registration_number
    final_registrations[unit] = registration
  end

  for index, tier in ipairs(tiers) do
    local original = originals[index]
    local source_position = {16 * index, 128}
    local destination_position = {16 * index, 160}
    local clone = assert(find_anchor(surface, destination_position, tier),
      "Area cloning did not create the " .. tier .. " anchor")
    local helper = assert_helper(clone, tier)
    assert(count_helpers(surface, source_position, tier) == 1,
      "Area cloning changed the source helper count")
    assert(count_helpers(surface, destination_position, tier) == 1,
      "Area cloning duplicated the " .. tier .. " helper")
    assert(helper.always_on and storage.pylights.anchors[clone.unit_number].always_on,
      "Area cloning lost the Always on setting")
    assert(assert_helper(original, tier).always_on,
      "Area cloning changed the original Always on setting")

    -- Real death fires the registered engine event immediately.
    remember_registration(clone)
    assert(clone.die(game.forces.enemy), "Could not kill the cloned anchor")
    assert(not helper.valid and count_helpers(surface, destination_position, tier) == 0,
      "Anchor death left a private lamp")

    -- Plain destroy raises no script_raised_destroy event. Leave the
    -- object-destroyed callback to the engine, without invoking it manually.
    remember_registration(original)
    original.destroy()
  end

  player.cursor_stack.clear()

  -- Object destruction registration is delivered at the end of the current
  -- or next tick. Wait only in test mode, then validate the actual callbacks.
  local verify_after = game.tick + 2
  script.on_nth_tick(1, function(event)
    if event.tick < verify_after then
      return
    end

    script.on_nth_tick(1, nil)
    local success, message = pcall(function()
      for unit, registration in pairs(final_registrations) do
        assert(storage.pylights.anchors[unit] == nil,
          "Actual object destruction left a stale anchor record")
        assert(storage.pylights.registration_to_anchor[registration] == nil,
          "Actual object destruction left a stale registration")
      end

      for _, case in ipairs(power_coverage_cases) do
        assert(case.solar_panel.is_connected_to_electric_network(),
          "The test solar panel did not join the electric network for " .. case.tier)
        assert(case.helper.is_connected_to_electric_network(),
          "The " .. case.tier .. " hidden lamp did not connect when only its footprint overlaps pole coverage")
      end

      for _, tier in ipairs(tiers) do
        local native_case = power_coverage_cases["native_" .. tier]
        assert(native_case.solar_panel.is_connected_to_electric_network(),
          "The native " .. tier .. " test solar panel did not join the electric network")
        assert(native_case.lamp.is_connected_to_electric_network(),
          "The native " .. tier .. " lamp did not connect when only its footprint overlaps pole coverage")
      end

      for index, tier in ipairs(tiers) do
        assert(count_helpers(surface, {16 * index, 128}, tier) == 0,
          "Plain destruction left a private lamp")
      end

      for _, case in ipairs(power_coverage_cases) do
        case.anchor.destroy({raise_destroy = true})
        case.pole.destroy()
        case.solar_panel.destroy()
      end
      for _, tier in ipairs(tiers) do
        local native_case = power_coverage_cases["native_" .. tier]
        native_case.lamp.destroy()
        native_case.pole.destroy()
        native_case.solar_panel.destroy()
      end
    end)

    if not success then
      log(message)
    end
    script.finish_test(success)
  end)
end

return tests
