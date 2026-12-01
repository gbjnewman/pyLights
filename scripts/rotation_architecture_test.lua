-- Experimental runtime for the rotatable-anchor proof of concept.

local directions = {"north", "east", "south", "west"}

storage.pylights_rotation_test_helpers = storage.pylights_rotation_test_helpers or {}
storage.pylights_rotation_test_registrations = storage.pylights_rotation_test_registrations or {}
storage.pylights_rotation_test_registration_anchors = storage.pylights_rotation_test_registration_anchors or {}

local helpers = storage.pylights_rotation_test_helpers
local registrations = storage.pylights_rotation_test_registrations
local registration_anchors = storage.pylights_rotation_test_registration_anchors
local direction_names = {
  [defines.direction.north] = "north",
  [defines.direction.east] = "east",
  [defines.direction.south] = "south",
  [defines.direction.west] = "west"
}

local function get_tier(entity_name)
  return string.match(entity_name, "^pylights%-([%a]+)%-rotation%-test%-anchor$")
end

local function helper_names(tier)
  local names = {}

  for _, direction in ipairs(directions) do
    table.insert(names, "pylights-" .. tier .. "-rotation-test-lamp-" .. direction)
  end

  return names
end

local function find_helpers(surface, position, tier)
  return surface.find_entities_filtered({
    area = {
      {position.x - 0.1, position.y - 0.1},
      {position.x + 0.1, position.y + 0.1}
    },
    name = helper_names(tier)
  })
end

local function register_anchor(anchor)
  local unit_number = anchor.unit_number

  if registrations[unit_number] then
    return
  end

  local registration = script.register_on_object_destroyed(anchor)
  registrations[unit_number] = registration
  registration_anchors[registration] = unit_number
end

local function remove_helper(anchor, player_index)
  local unit_number = anchor.unit_number
  local helper = helpers[unit_number]

  if helper and helper.valid then
    helper.destroy({
      player = player_index,
      undo_index = player_index and 1 or nil
    })
  end

  helpers[unit_number] = nil

  local registration = registrations[unit_number]

  if registration then
    registrations[unit_number] = nil
    registration_anchors[registration] = nil
  end
end

local function sync_helper(anchor, player_index)
  if not (anchor and anchor.valid) then
    return
  end

  local tier = get_tier(anchor.name)
  local direction = direction_names[anchor.direction]

  if not tier or not direction then
    return
  end

  register_anchor(anchor)
  remove_helper(anchor, player_index)

  local helper = anchor.surface.create_entity({
    name = "pylights-" .. tier .. "-rotation-test-lamp-" .. direction,
    position = anchor.position,
    direction = anchor.direction,
    mirror = anchor.mirroring,
    force = anchor.force,
    quality = anchor.quality.name,
    player = player_index,
    undo_index = player_index and 1 or nil,
    create_build_effect_smoke = false,
    spawn_decorations = false
  })

  assert(helper, "Could not create helper lamp for " .. anchor.name)
  helpers[anchor.unit_number] = helper
end

local function on_built(event)
  sync_helper(event.entity, event.player_index)
end

local function on_rotated(event)
  sync_helper(event.entity, event.player_index)
end

local function on_object_destroyed(event)
  local unit_number = registration_anchors[event.registration_number]

  if not unit_number then
    return
  end

  local helper = helpers[unit_number]

  if helper and helper.valid then
    helper.destroy()
  end

  helpers[unit_number] = nil
  registrations[unit_number] = nil
  registration_anchors[event.registration_number] = nil
end

local function on_cloned(event)
  sync_helper(event.destination)
end

local function on_flipped(event)
  sync_helper(event.entity, event.player_index)
end

local function on_blueprint_settings_pasted(event)
  sync_helper(event.destination or event.entity, event.player_index)
end

local function on_teleported(event)
  sync_helper(event.entity)
end

local function on_removed(event)
  local entity = event.entity

  if not (entity and entity.valid) then
    return
  end

  local tier = get_tier(entity.name)

  if tier then
    remove_helper(entity, event.player_index)
  end
end

script.on_event({
  defines.events.on_built_entity,
  defines.events.on_robot_built_entity,
  defines.events.on_space_platform_built_entity,
  defines.events.script_raised_built,
  defines.events.script_raised_revive
}, on_built)

script.on_event(defines.events.on_player_rotated_entity, on_rotated)
script.on_event(defines.events.on_object_destroyed, on_object_destroyed)
script.on_event(defines.events.on_entity_cloned, on_cloned)
script.on_event(defines.events.on_player_flipped_entity, on_flipped)
script.on_event(defines.events.on_blueprint_settings_pasted, on_blueprint_settings_pasted)
script.on_event(defines.events.script_raised_teleported, on_teleported)

script.on_event({
  defines.events.on_player_mined_entity,
  defines.events.on_robot_mined_entity,
  defines.events.on_space_platform_mined_entity,
  defines.events.on_entity_died,
  defines.events.script_raised_destroy
}, on_removed)
