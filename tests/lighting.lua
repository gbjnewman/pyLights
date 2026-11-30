local tests = {}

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
  assert(prototypes.entity["pylights-test-cone"],
    "The hidden vanilla-cone test prototype is missing")

  local surface = player.surface

  -- The headless scenario starts its test player as a spectator. Use the
  -- god controller so the cursor and undo APIs match normal interactive use.
  if player.controller_type ~= defines.controllers.god then
    player.set_controller({type = defines.controllers.god})
  end

  assert(player.cursor_stack,
    "The headless test player has no cursor stack in the god controller")

  -- The hidden diagnostic lamp must be a real placeable lamp prototype.
  local test_lamp = create_entity(surface, "pylights-test-cone", {32, 32}, player.force)
  assert(test_lamp.valid and test_lamp.name == "pylights-test-cone")
  test_lamp.destroy()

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
