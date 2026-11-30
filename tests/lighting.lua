local tests = {}

local diagnostic_lamps = {
  "pylights-test-cone",
  "pylights-test-size-8",
  "pylights-test-size-16",
  "pylights-test-size-32",
  "pylights-test-size-75",
  "pylights-test-scale-4",
  "pylights-test-scale-6",
  "pylights-test-scale-8",
  "pylights-test-scale-10",
  "pylights-test-shift-zero"
}

local function invoke_rotation(player, handler)
  handler({
    player_index = player.index,
    tick = game.tick
  })
end

local function create_entity(surface, name, position, force)
  surface.request_to_generate_chunks(position, 1)
  surface.force_generate_chunk_requests()

  local safe_position = assert(surface.find_non_colliding_position(name, position, 32, 1),
    "No non-colliding position for " .. name)

  return assert(surface.create_entity({
    name = name,
    position = safe_position,
    force = force
  }), "Could not create " .. name)
end

function tests.run(player)
  -- The headless scenario starts with a spectator controller. Switch to god
  -- so cursor and selection APIs behave like normal interactive play.
  if player.controller_type ~= defines.controllers.god then
    player.set_controller({type = defines.controllers.god})
  end

  assert(player.cursor_stack,
    "The headless test player has no cursor stack in the god controller")

  local surface = player.surface

  -- Every diagnostic variant must be a valid engine prototype and entity.
  for index, name in ipairs(diagnostic_lamps) do
    assert(prototypes.entity[name], "Missing diagnostic prototype: " .. name)

    local lamp = create_entity(
      surface,
      name,
      {32 + index * 3, 32},
      player.force
    )

    assert(lamp.valid and lamp.name == name)
    lamp.destroy()
  end

  -- The zero-shift diagnostic keeps the tested beam geometry but moves only
  -- the light origin to the lamp entity's centre.
  local zero_shift_light = assert(
    prototypes.entity["pylights-test-shift-zero"].light,
    "The zero-shift diagnostic has no light definition"
  )
  assert(zero_shift_light.size == 2)
  assert(zero_shift_light.picture.scale == 10)
  assert(zero_shift_light.shift.x == 0 and zero_shift_light.shift.y == 0,
    "The zero-shift diagnostic does not originate at the entity centre")

  -- Exercise the actual registered handler rather than a copied test version.
  local handler = assert(script.get_event_handler("pylights-rotate-floodlight"),
    "The linked Rotate event handler is not registered")

  local entity = create_entity(surface, "pylights-small-north", {48, 48}, player.force)
  player.selected = entity

  -- A held item must take precedence over rotating a selected building.
  player.cursor_stack.clear()
  assert(player.cursor_stack.set_stack({name = "iron-plate", count = 1}))
  invoke_rotation(player, handler)
  assert(entity.valid and player.selected == entity,
    "The selected floodlight rotated while the cursor held an item")
  player.cursor_stack.clear()

  -- A cursor ghost must also take precedence over rotating a selected building.
  player.cursor_ghost = "iron-plate"
  invoke_rotation(player, handler)
  assert(entity.valid and player.selected == entity,
    "The selected floodlight rotated while the cursor held a ghost")
  player.cursor_ghost = nil

  for _, name in ipairs({
    "pylights-small-east",
    "pylights-small-south",
    "pylights-small-west",
    "pylights-small-north"
  }) do
    invoke_rotation(player, handler)
    assert(player.selected and player.selected.valid
      and player.selected.name == name,
      "Rotate did not advance to " .. name)
  end

  player.selected.destroy()
  player.selected = nil

  -- The same input must leave ordinary entities untouched.
  local chest = create_entity(surface, "steel-chest", {64, 64}, player.force)
  player.selected = chest

  invoke_rotation(player, handler)

  assert(chest.valid and player.selected == chest,
    "The Rotate control changed a non-floodlight entity")

  chest.destroy()
  player.selected = nil
end

return tests
