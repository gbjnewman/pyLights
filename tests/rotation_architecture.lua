local tests = {}

local function create_chunks(surface, position)
  surface.request_to_generate_chunks(position, 1)
  surface.force_generate_chunk_requests()
end

local function find_anchor(surface, position)
  local found = surface.find_entities_filtered({
    area = {
      {position[1] - 2, position[2] - 2},
      {position[1] + 2, position[2] + 2}
    },
    name = "pylights-small-rotation-test-anchor"
  })

  return found[1]
end

local function find_helper(surface, position, direction)
  local found = surface.find_entities_filtered({
    area = {
      {position[1] - 2, position[2] - 2},
      {position[1] + 2, position[2] + 2}
    },
    name = "pylights-small-rotation-test-lamp-" .. direction
  })

  return found[1]
end

local function count_helpers(surface, position)
  local names = {
    "pylights-small-rotation-test-lamp-north",
    "pylights-small-rotation-test-lamp-east",
    "pylights-small-rotation-test-lamp-south",
    "pylights-small-rotation-test-lamp-west"
  }

  return #surface.find_entities_filtered({
    area = {
      {position[1] - 2, position[2] - 2},
      {position[1] + 2, position[2] + 2}
    },
    name = names
  })
end

function tests.run(player)
  if player.controller_type ~= defines.controllers.god then
    player.set_controller({type = defines.controllers.god})
  end

  local surface = player.surface
  local item_name = "pylights-small-rotation-test-item"
  local position = {112, 112}

  create_chunks(surface, position)
  player.cursor_stack.clear()
  assert(player.cursor_stack.set_stack({name = item_name, count = 1}))

  assert(player.can_build_from_cursor({
    position = position,
    direction = defines.direction.east
  }), "The directional test item cannot be built")

  player.build_from_cursor({
    position = position,
    direction = defines.direction.east
  })

  local anchor = assert(find_anchor(surface, position),
    "The rotatable anchor was not placed from the cursor")

  assert(anchor.unit_number,
    "The rotatable anchor has no unit_number for helper tracking")
  assert(anchor.supports_direction,
    "simple-entity-with-owner did not report direction support")
  assert(anchor.prototype.secondary_draw_order == -1,
    "The visible anchor is not ordered below the lamp overlay")
  assert(anchor.direction == defines.direction.east,
    "The anchor did not retain the requested placement direction")
  assert(count_helpers(surface, position) == 1,
    "Building the anchor did not create exactly one lamp helper")
  assert(find_helper(surface, position, "east"),
    "The east-facing helper lamp was not created")

  local build_actions = player.undo_redo_stack.get_undo_item(1)
  assert(#build_actions == 2,
    "The helper lamp was not grouped with the anchor placement undo action")

  assert(anchor.rotate({by_player = player}),
    "The anchor refused native entity rotation")
  assert(anchor.direction == defines.direction.south,
    "The anchor did not rotate east to south")
  assert(count_helpers(surface, position) == 1,
    "Rotation left duplicate helper lamps")
  assert(find_helper(surface, position, "south"),
    "Rotation did not replace the east helper with the south helper")

  local rotation_actions = player.undo_redo_stack.get_undo_item(1)
  assert(#rotation_actions == 3,
    "The helper replacement was not grouped with the anchor rotation undo action")

  local expected = {
    west = defines.direction.west,
    north = defines.direction.north,
    east = defines.direction.east
  }

  for _, direction in ipairs({"west", "north", "east"}) do
    assert(anchor.rotate({by_player = player}),
      "The anchor refused rotation to " .. direction)
    assert(anchor.direction == expected[direction],
      "The anchor did not rotate to " .. direction)
    assert(find_helper(surface, position, direction),
      "Rotation did not create the " .. direction .. " helper")
    assert(count_helpers(surface, position) == 1,
      "Rotation left duplicate helper lamps")
  end

  local helper = find_helper(surface, position, "east")
  assert(helper and not helper.prototype.selectable_in_game,
    "The helper lamp is selectable in-game")
  assert(helper and helper.prototype.energy_source.type == "electric",
    "The helper lamp does not use Factorio's electric energy source")
  assert(helper and helper.prototype.light,
    "The helper lamp has no native light definition")
  assert(helper and #helper.prototype.collision_mask.layers == 0,
    "The helper lamp has a collision mask")
  anchor.destroy({raise_destroy = true})
  assert(count_helpers(surface, position) == 0,
    "Destroying the anchor left an orphaned helper lamp")

  player.cursor_stack.clear()
end

return tests
