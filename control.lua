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
      helper.destroy({
        player = player_index,
        undo_index = 1
      })
    else
      helper.destroy()
    end
  end

  record.helper = nil
end

local function remove_helper(anchor, player_index)
  if not (anchor and anchor.valid and anchor.unit_number) then
    return
  end

  local state = get_state()
  local record = state.anchors[anchor.unit_number]

  if record then
    destroy_helper(record, player_index)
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
      helper = nil
    }

    state.anchors[unit_number] = record
    state.registration_to_anchor[registration_number] = unit_number
  end

  local expected_name = "pylights-" .. tier .. "-lamp-" .. direction
  local helper = record.helper

  if helper and helper.valid
    and helper.name == expected_name
    and helper.position.x == anchor.position.x
    and helper.position.y == anchor.position.y
    and helper.force == anchor.force
    and helper.quality.name == anchor.quality.name
    and helper.mirroring == anchor.mirroring then
    return
  end

  destroy_helper(record, player_index)

  helper = anchor.surface.create_entity({
    name = expected_name,
    position = anchor.position,
    mirror = anchor.mirroring,
    force = anchor.force,
    quality = anchor.quality.name,
    snap_to_grid = false,
    player = player_index,
    undo_index = player_index and 1 or nil,
    create_build_effect_smoke = false,
    spawn_decorations = false
  })

  assert(helper, "Could not create lamp helper for " .. anchor.name)
  record.helper = helper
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
  remove_helper(event.entity, event.player_index)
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

local function initialize_storage()
  get_state()
end

local lighting_tests
local performance_tests
local benchmark_mode
local benchmark_count

if script.test_arg == "pylights" then
  -- Factorio requires modules to be loaded while control.lua is being parsed.
  lighting_tests = require("tests.lighting")
elseif script.test_arg then
  benchmark_mode, benchmark_count =
    string.match(script.test_arg, "^pylights%-benchmark%-(%a+)%-(%d+)$")

  if benchmark_mode == "baseline" or benchmark_mode == "new" then
    performance_tests = require("tests.performance")
    benchmark_count = tonumber(benchmark_count)
  else
    benchmark_mode = nil
    benchmark_count = nil
  end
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
elseif benchmark_mode then
  script.on_init(function()
    initialize_storage()
    performance_tests.run(benchmark_mode, benchmark_count)
  end)
else
  script.on_init(initialize_storage)
end
