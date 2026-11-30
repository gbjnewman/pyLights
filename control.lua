local next_direction = {
  north = "east",
  east = "south",
  south = "west",
  west = "north"
}

local function rotate_floodlight(event)
  local player = game.get_player(event.player_index)

  if not player then
    return
  end

  local cursor_stack = player.cursor_stack

  if (cursor_stack and cursor_stack.valid_for_read) or player.cursor_ghost then
    return
  end

  local entity = player.selected

  if not (entity and entity.valid) then
    return
  end

  local tier, direction = string.match(entity.name, "^pylights%-([%a]+)%-([%a]+)$")

  if not tier or not next_direction[direction] then
    return
  end

  local old_name = entity.name
  local next_name = "pylights-" .. tier .. "-" .. next_direction[direction]
  local surface = entity.surface
  local position = entity.position
  local force = entity.force
  local quality = entity.quality.name
  local health = entity.health
  local destructible = entity.destructible
  local minable_flag = entity.minable_flag
  local operable = entity.operable
  local last_user = entity.last_user
  local marked_for_deconstruction = entity.to_be_deconstructed()

  if not entity.destroy({raise_destroy = false, player = player, undo_index = 0}) then
    return
  end

  local replacement = surface.create_entity({
    name = next_name,
    position = position,
    force = force,
    quality = quality,
    snap_to_grid = false,
    create_build_effect_smoke = false,
    spawn_decorations = false,
    player = player,
    undo_index = 1
  })

  if not replacement then
    replacement = surface.create_entity({
      name = old_name,
      position = position,
      force = force,
      quality = quality,
      snap_to_grid = false,
      create_build_effect_smoke = false,
      spawn_decorations = false,
      player = player,
      undo_index = 1
    })
  end

  if not replacement then
    player.selected = nil
    return
  end

  replacement.health = math.min(health, replacement.max_health)
  replacement.destructible = destructible
  replacement.minable_flag = minable_flag
  replacement.operable = operable

  if last_user then
    replacement.last_user = last_user
  end

  if marked_for_deconstruction then
    replacement.order_deconstruction(force, player, 1)
  end

  player.selected = replacement
end

script.on_event("pylights-rotate-floodlight", rotate_floodlight)

-- The native Factorio scenario test is activated only when the CI workflow
-- supplies --test-arg pylights. It is not part of normal gameplay.
if script.test_arg == "pylights" then
  -- Factorio requires modules to be loaded while control.lua is being parsed.
  local lighting_tests = require("tests.lighting")
  local test_started = false

  local function run_tests()
    if test_started then
      return
    end

    local player = game.players[1]

    if not player then
      return
    end

    test_started = true

    local success, message = pcall(function()
      lighting_tests.run(player)
    end)

    if not success then
      log(message)
    end

    script.finish_test(success)
  end

  script.on_init(run_tests)
  script.on_event(defines.events.on_player_created, run_tests)
end
