local directions = {
  [defines.direction.north] = "north",
  [defines.direction.east] = "east",
  [defines.direction.south] = "south",
  [defines.direction.west] = "west"
}

local tiers = {"small", "medium", "large", "huge"}
local anchor_tiers = {}
local anchor_names = {}

for _, tier in ipairs(tiers) do
  local anchor_name = "pylights-" .. tier .. "-anchor"
  anchor_tiers[anchor_name] = tier
  table.insert(anchor_names, anchor_name)
end

-- The rendered lamp artwork extends beyond the building selection box.
-- Keep the actual selection/placement footprint unchanged, but allow clicks
-- on the visible overhang to open the settings panel.
local anchor_click_radii = {
  ["pylights-small-anchor"] = 1.0,
  ["pylights-medium-anchor"] = 1.75,
  ["pylights-large-anchor"] = 2.5,
  ["pylights-huge-anchor"] = 3.0
}

local maximum_anchor_click_radius = 3.0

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
local clone_filters = make_name_filters(anchor_names)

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
  helper.always_on = record.always_on
  record.helper = helper
end

local function open_settings_gui(player, anchor, record)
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
    state = record.always_on,
    tags = {unit_number = anchor.unit_number}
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

local function find_anchor_at_position(surface, position)
  local candidates = surface.find_entities_filtered({
    position = position,
    radius = maximum_anchor_click_radius,
    name = anchor_names
  })
  local nearest_anchor
  local nearest_distance_squared

  for _, candidate in ipairs(candidates) do
    local click_radius = anchor_click_radii[candidate.name]
    local x_offset = position.x - candidate.position.x
    local y_offset = position.y - candidate.position.y
    local distance_squared = x_offset * x_offset + y_offset * y_offset

    if click_radius and distance_squared <= click_radius * click_radius
      and (not nearest_distance_squared
        or distance_squared < nearest_distance_squared) then
      nearest_anchor = candidate
      nearest_distance_squared = distance_squared
    end
  end

  return nearest_anchor
end

local function on_open_settings(event)
  local player = game.get_player(event.player_index)

  if not player or not player.valid or event.in_gui
    or not event.cursor_position or not player.is_cursor_empty()
    or player.cursor_ghost then
    return
  end

  player.update_selected_entity(event.cursor_position)

  local anchor = player.selected

  if anchor and anchor.valid then
    if not anchor_tiers[anchor.name] then
      return
    end
  else
    -- A lamp head can be visibly outside the anchor's selection box.
    -- Resolve that artwork overhang without changing the building footprint.
    anchor = find_anchor_at_position(player.surface, event.cursor_position)
  end

  if not (anchor and anchor.valid and anchor_tiers[anchor.name]) then
    return
  end

  local record = get_state().anchors[anchor.unit_number]

  if not (record and record.helper and record.helper.valid) then
    return
  end

  if record.always_on == nil then
    record.always_on = record.helper.always_on
  end

  open_settings_gui(player, anchor, record)
end

local function on_always_on_changed(event)
  local checkbox = event.element

  if checkbox.name ~= "pylights-settings-always-on" then
    return
  end

  local tags = checkbox.tags
  local unit_number = tags and tags.unit_number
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

local function on_built(event)
  sync_helper(event.entity, event.player_index)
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
  sync_helper(event.destination)
end

local function on_teleported(event)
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
script.on_event(defines.events.on_gui_checked_state_changed, on_always_on_changed)
script.on_event(defines.events.on_gui_click, on_settings_close_clicked)
script.on_event(defines.events.on_gui_closed, on_gui_closed)

local function initialize_storage()
  get_state()
end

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
    lighting_tests.run(player)
  end)

  if not success then
    log(message)
  end

  script.finish_test(success)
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
