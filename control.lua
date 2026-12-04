local directions = {
  [defines.direction.north] = "north",
  [defines.direction.east] = "east",
  [defines.direction.south] = "south",
  [defines.direction.west] = "west"
}

local tiers = {"small", "medium", "large", "huge"}
local anchor_tiers = {}
local electric_anchor_names = {}
local placement_anchor_tiers = {}
local native_lamp_indices = {}
local native_lamp_names = {}
local native_lamp_directions = {"north", "east", "south", "west"}
local anchor_names = {}
local clone_names = {}

for _, tier in ipairs(tiers) do
  local item_name = "pylights-" .. tier
  local legacy_anchor_name = item_name .. "-anchor"
  local electric_anchor_name = item_name .. "-anchor-electric"

  -- Keep the original anchor prototypes for existing saves and blueprints.
  anchor_tiers[legacy_anchor_name] = tier
  anchor_tiers[electric_anchor_name] = tier
  electric_anchor_names[electric_anchor_name] = true
  table.insert(anchor_names, legacy_anchor_name)
  table.insert(anchor_names, electric_anchor_name)
  table.insert(clone_names, legacy_anchor_name)
  table.insert(clone_names, electric_anchor_name)

  for _, direction in pairs(directions) do
    table.insert(clone_names, item_name .. "-lamp-" .. direction)
  end
end

-- Each tier uses an electrical interface only for placement preview; successful
-- builds are replaced by one native lamp with the matching tier and direction.
for _, tier in ipairs(tiers) do
  local item_name = "pylights-" .. tier
  local placement_anchor = item_name .. "-native-placement-anchor"

  placement_anchor_tiers[placement_anchor] = tier
  anchor_tiers[placement_anchor] = tier
  electric_anchor_names[placement_anchor] = true
  table.insert(anchor_names, placement_anchor)
  table.insert(clone_names, placement_anchor)

  for index, direction in ipairs(native_lamp_directions) do
    local name = item_name .. "-native-" .. direction
    native_lamp_indices[name] = {tier = tier, index = index}
    native_lamp_names[name] = true
  end
end

local function make_name_filters(names)
  local filters = {}

  for _, name in ipairs(names) do
    table.insert(filters, {
      filter = "name",
      name = name
    })
  end

  return filters
end

local anchor_filters = make_name_filters(anchor_names)
local clone_filters = make_name_filters(clone_names)

local function get_state()
  storage.pylights = storage.pylights or {}
  storage.pylights.anchors = storage.pylights.anchors or {}
  storage.pylights.registration_to_anchor =
    storage.pylights.registration_to_anchor or {}

  return storage.pylights
end

local function destroy_helper(record, player_index)
  local helper = record.helper

  if helper and helper.valid then
    if player_index then
      -- A latest-item index is not guaranteed to exist. Let Factorio select
      -- the appropriate undo item automatically.
      helper.destroy({
        player = player_index
      })
    else
      helper.destroy()
    end
  end

  record.helper = nil
end

local function remove_helper(anchor)
  if not (anchor and anchor.valid and anchor.unit_number) then
    return
  end

  local state = get_state()
  local record = state.anchors[anchor.unit_number]

  if record then
    -- Helper removal is a consequence of removing the anchor, not a separate
    -- player action that should create its own undo entry.
    destroy_helper(record)
  end
end

local function sync_helper(anchor, player_index)
  if not (anchor and anchor.valid and anchor.unit_number) then
    return
  end

  -- Legacy electrical anchors are zeroed after construction; their hidden
  -- lamp helper is the sole consumer. Native placement proxies are replaced
  -- before this path runs.
  if electric_anchor_names[anchor.name] then
    anchor.power_usage = 0
  end

  local tier = anchor_tiers[anchor.name]
  local direction = directions[anchor.direction]

  if not (tier and direction) then
    return
  end

  local state = get_state()
  local unit_number = anchor.unit_number
  local record = state.anchors[unit_number]

  if not record then
    local registration_number = script.register_on_object_destroyed(anchor)

    record = {
      registration_number = registration_number,
      helper = nil,
      always_on = false
    }

    state.anchors[unit_number] = record
    state.registration_to_anchor[registration_number] = unit_number
  end

  local expected_name = "pylights-" .. tier .. "-lamp-" .. direction
  local helper = record.helper

  if record.always_on == nil then
    record.always_on = helper and helper.valid and helper.always_on or false
  end

  if helper and helper.valid
    and helper.name == expected_name
    and helper.surface == anchor.surface
    and helper.position.x == anchor.position.x
    and helper.position.y == anchor.position.y
    and helper.force == anchor.force
    and helper.quality.name == anchor.quality.name
    and helper.mirroring == anchor.mirroring then
    return
  end

  destroy_helper(record, player_index)

  -- Factorio selects the appropriate undo item automatically when a player
  -- is supplied. Do not assume that undo item 1 exists for every event.
  helper = anchor.surface.create_entity({
    name = expected_name,
    position = anchor.position,
    mirror = anchor.mirroring,
    force = anchor.force,
    quality = anchor.quality.name,
    snap_to_grid = false,
    player = player_index,
    create_build_effect_smoke = false,
    spawn_decorations = false
  })

  assert(helper, "Could not create lamp helper for " .. anchor.name)
  -- The visible anchor is the building that takes damage; its private
  -- lamp must not be destroyed independently by an explosion or fire.
  helper.destructible = false
  helper.always_on = record.always_on
  record.helper = helper
end

local function open_settings_gui(player, entity, always_on)
  local screen = player.gui.screen
  local previous_frame = screen["pylights-settings-frame"]

  if previous_frame then
    if player.opened == previous_frame then
      player.opened = nil
    end

    previous_frame.destroy()
  end

  local frame = screen.add({
    type = "frame",
    name = "pylights-settings-frame",
    direction = "vertical",
    caption = {"gui-pylights.settings"}
  })

  frame.auto_center = true
  frame.add({
    type = "checkbox",
    name = "pylights-settings-always-on",
    caption = {"gui-pylights.always-on"},
    state = always_on,
    tags = {unit_number = entity.unit_number}
  })
  frame.add({
    type = "label",
    caption = {"gui-pylights.always-on-description"}
  })
  frame.add({
    type = "button",
    name = "pylights-settings-close",
    caption = {"gui-pylights.close"}
  })

  frame.force_auto_center()
  player.opened = frame
end

local function on_open_settings(event)
  local player = game.get_player(event.player_index)

  if not player or not player.valid or event.in_gui
    or not event.cursor_position or not player.is_cursor_empty()
    or player.cursor_ghost then
    return
  end

  player.update_selected_entity(event.cursor_position)

  local entity = player.selected

  if not (entity and entity.valid) then
    return
  end

  if native_lamp_names[entity.name] then
    open_settings_gui(player, entity, entity.always_on)
    return
  end

  if not anchor_tiers[entity.name] then
    return
  end

  local record = get_state().anchors[entity.unit_number]

  if not (record and record.helper and record.helper.valid) then
    return
  end

  if record.always_on == nil then
    record.always_on = record.helper.always_on
  end

  open_settings_gui(player, entity, record.always_on)
end

local function on_always_on_changed(event)
  local checkbox = event.element

  if checkbox.name ~= "pylights-settings-always-on" then
    return
  end

  local tags = checkbox.tags
  local unit_number = tags and tags.unit_number
  local entity = unit_number and game.get_entity_by_unit_number(unit_number)

  if entity and entity.valid and native_lamp_names[entity.name] then
    entity.always_on = checkbox.state
    return
  end

  local record = unit_number and get_state().anchors[unit_number]

  if not (record and record.helper and record.helper.valid) then
    return
  end

  record.always_on = checkbox.state
  record.helper.always_on = checkbox.state
end

local function on_settings_close_clicked(event)
  if event.element.name ~= "pylights-settings-close" then
    return
  end

  local player = game.get_player(event.player_index)

  if player then
    player.opened = nil
  end
end

local function on_gui_closed(event)
  local element = event.element

  if element and element.valid and element.name == "pylights-settings-frame" then
    element.destroy()
  end
end

local function replace_native_placement_anchor(anchor, player_index)
  local tier = placement_anchor_tiers[anchor.name]
  local direction = directions[anchor.direction]

  if not (tier and direction) then
    return false
  end

  local health = anchor.health
  local lamp = anchor.surface.create_entity({
    name = "pylights-" .. tier .. "-native-" .. direction,
    position = anchor.position,
    force = anchor.force,
    quality = anchor.quality.name,
    fast_replace = true,
    player = player_index,
    create_build_effect_smoke = false,
    spawn_decorations = false
  })

  if not lamp then
    log("pyLights: native lamp fast-replace failed; retaining the two-entity fallback.")
    return false
  end

  if health then
    lamp.health = health
  end

  return true
end

local function on_built(event)
  if placement_anchor_tiers[event.entity.name]
    and replace_native_placement_anchor(event.entity, event.player_index) then
    return
  end

  sync_helper(event.entity, event.player_index)
end

local function rotate_native_lamp(event, step)
  local player = game.get_player(event.player_index)

  if not player or not player.valid or player.opened
    or not event.cursor_position or not player.is_cursor_empty()
    or player.cursor_ghost then
    return
  end

  player.update_selected_entity(event.cursor_position)
  local lamp = player.selected
  local lamp_variant = lamp and native_lamp_indices[lamp.name]

  if not lamp_variant then
    return
  end

  local next_index = (lamp_variant.index - 1 + step) % #native_lamp_directions + 1
  local next_name = "pylights-" .. lamp_variant.tier
    .. "-native-" .. native_lamp_directions[next_index]
  local health = lamp.health
  local always_on = lamp.always_on
  local minable_flag = lamp.minable_flag
  local destructible = lamp.destructible

  local replacement = lamp.surface.create_entity({
    name = next_name,
    position = lamp.position,
    force = lamp.force,
    quality = lamp.quality.name,
    fast_replace = true,
    player = player.index,
    create_build_effect_smoke = false,
    spawn_decorations = false
  })

  if not replacement then
    log("pyLights: native lamp rotation fast-replace failed.")
    return
  end

  if health then
    replacement.health = health
  end
  replacement.always_on = always_on
  replacement.minable_flag = minable_flag
  replacement.destructible = destructible
end

local function on_rotate_native_lamp(event)
  rotate_native_lamp(event, 1)
end

local function on_reverse_rotate_native_lamp(event)
  rotate_native_lamp(event, -1)
end

local function on_rotated(event)
  sync_helper(event.entity, event.player_index)
end

local function on_flipped(event)
  sync_helper(event.entity, event.player_index)
end

local function on_blueprint_settings_pasted(event)
  sync_helper(event.entity, event.player_index)
end

local function on_cloned(event)
  local destination = event.destination

  if not (destination and destination.valid) then
    return
  end

  if placement_anchor_tiers[destination.name] then
    on_built({entity = destination})
    return
  end

  if not anchor_tiers[destination.name] then
    -- Area cloning also clones private lamps. The cloned anchor creates
    -- its own tracked helper, so discard any independently cloned helper.
    destination.destroy()
    return
  end

  sync_helper(destination)

  local state = get_state()
  local source_record = state.anchors[event.source.unit_number]
  local record = state.anchors[destination.unit_number]

  if source_record and record then
    record.always_on = source_record.always_on
    record.helper.always_on = record.always_on
  end
end

local function on_teleported(event)
  if placement_anchor_tiers[event.entity.name] then
    on_built({entity = event.entity})
    return
  end

  sync_helper(event.entity)
end

local function on_removed(event)
  remove_helper(event.entity)
end

local function on_object_destroyed(event)
  local state = get_state()
  local unit_number = state.registration_to_anchor[event.registration_number]

  if not unit_number then
    return
  end

  local record = state.anchors[unit_number]

  if record then
    destroy_helper(record)
    state.anchors[unit_number] = nil
  end

  state.registration_to_anchor[event.registration_number] = nil
end

script.on_event(defines.events.on_built_entity, on_built, anchor_filters)
script.on_event(defines.events.on_robot_built_entity, on_built, anchor_filters)
script.on_event(defines.events.on_space_platform_built_entity, on_built, anchor_filters)
script.on_event(defines.events.script_raised_built, on_built, anchor_filters)
script.on_event(defines.events.script_raised_revive, on_built, anchor_filters)

script.on_event(defines.events.on_player_rotated_entity, on_rotated)
script.on_event(defines.events.on_player_flipped_entity, on_flipped)
script.on_event(defines.events.on_blueprint_settings_pasted, on_blueprint_settings_pasted)
script.on_event(defines.events.on_entity_cloned, on_cloned, clone_filters)
script.on_event(defines.events.script_raised_teleported, on_teleported, anchor_filters)

script.on_event(defines.events.on_player_mined_entity, on_removed, anchor_filters)
script.on_event(defines.events.on_robot_mined_entity, on_removed, anchor_filters)
script.on_event(defines.events.on_space_platform_mined_entity, on_removed, anchor_filters)
script.on_event(defines.events.on_entity_died, on_removed, anchor_filters)
script.on_event(defines.events.script_raised_destroy, on_removed, anchor_filters)
script.on_event(defines.events.on_object_destroyed, on_object_destroyed)

script.on_event("pylights-open-settings", on_open_settings)
script.on_event("pylights-rotate-native-lamp", on_rotate_native_lamp)
script.on_event("pylights-reverse-rotate-native-lamp", on_reverse_rotate_native_lamp)
script.on_event(defines.events.on_gui_checked_state_changed, on_always_on_changed)
script.on_event(defines.events.on_gui_click, on_settings_close_clicked)
script.on_event(defines.events.on_gui_closed, on_gui_closed)

local function initialize_storage()
  get_state()
end

-- Existing players earned floodlights through distribution research rather
-- than lighting research. Transfer those unlocks once when upgrading.
local function migrate_floodlight_research(event, forces)
  local change = event.mod_changes["pylights"]
  local old_version = change and change.old_version
  local patch = old_version and old_version:match("^0%.1%.(%d+)$")

  if not patch or tonumber(patch) > 14 then
    return
  end

  local fallback_technologies = {
    "lamp",
    "electric-energy-distribution-1",
    "electric-energy-distribution-2",
    "electric-energy-distribution-2"
  }

  for _, force in pairs(forces) do
    local highest_tier = 0

    for index = 1, #tiers do
      local old_technology = force.technologies["electric-energy-distribution-" .. index]
        or force.technologies[fallback_technologies[index]]

      if old_technology and old_technology.researched then
        highest_tier = index
      end
    end

    -- The new technologies form a chain. Retain the highest previously
    -- available floodlight and its earlier lighting tiers, not other research.
    for index = 1, highest_tier do
      force.technologies["pylights-floodlighting-" .. index].researched = true
    end
  end
end

script.on_configuration_changed(function(event)
  migrate_floodlight_research(event, game.forces)
end)

local lighting_tests

if script.test_arg == "pylights" then
  -- Factorio requires modules to be loaded while control.lua is being parsed.
  lighting_tests = require("tests.lighting")
end

local function run_tests()
  local player = game.players[1]

  if not player then
    return
  end

  local success, message = pcall(function()
    lighting_tests.run(player, migrate_floodlight_research)
  end)

  if not success then
    log(message)
    script.finish_test(false)
  end
  -- The test module finishes after verifying deferred destruction events.
end

if script.test_arg == "pylights" then
  script.on_init(function()
    initialize_storage()
    run_tests()
  end)

  script.on_event(defines.events.on_player_created, run_tests)
else
  script.on_init(initialize_storage)
end
