local tests = {}

local function create_chunks(surface, position)
  surface.request_to_generate_chunks(position, 1)
  surface.force_generate_chunk_requests()
end

local function find_anchor(surface, position, tier)
  local found = surface.find_entities_filtered({
    area = {
      {position[1] - 3, position[2] - 3},
      {position[1] + 3, position[2] + 3}
    },
    name = "pylights-" .. tier .. "-rotation-test-anchor"
  })

  return found[1]
end

local function find_helper(surface, position, tier, direction)
  local found = surface.find_entities_filtered({
    area = {
      {position[1] - 0.1, position[2] - 0.1},
      {position[1] + 0.1, position[2] + 0.1}
    },
    name = "pylights-" .. tier .. "-rotation-test-lamp-" .. direction
  })

  return found[1]
end

local function count_helpers(surface, position, tier)
  local names = {
    "pylights-" .. tier .. "-rotation-test-lamp-north",
    "pylights-" .. tier .. "-rotation-test-lamp-east",
    "pylights-" .. tier .. "-rotation-test-lamp-south",
    "pylights-" .. tier .. "-rotation-test-lamp-west"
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

  local anchor = assert(find_anchor(surface, position, "small"),
    "The rotatable anchor was not placed from the cursor")

  assert(anchor.unit_number,
    "The rotatable anchor has no unit_number for helper tracking")
  assert(anchor.supports_direction,
    "simple-entity-with-owner did not report direction support")
  assert(anchor.direction == defines.direction.east,
    "The anchor did not retain the requested placement direction")
  assert(count_helpers(surface, position, "small") == 1,
    "Building the anchor did not create exactly one lamp helper")
  assert(find_helper(surface, position, "small", "east"),
    "The east-facing helper lamp was not created")

  local build_actions = player.undo_redo_stack.get_undo_item(1)
  assert(#build_actions == 2,
    "The helper lamp was not grouped with the anchor placement undo action")

  assert(anchor.rotate({by_player = player}),
    "The anchor refused native entity rotation")
  assert(anchor.direction == defines.direction.south,
    "The anchor did not rotate east to south")
  assert(count_helpers(surface, position, "small") == 1,
    "Rotation left duplicate helper lamps")
  assert(find_helper(surface, position, "small", "south"),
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
    assert(find_helper(surface, position, "small", direction),
      "Rotation did not create the " .. direction .. " helper")
    assert(count_helpers(surface, position, "small") == 1,
      "Rotation left duplicate helper lamps")
  end

  local helper = find_helper(surface, position, "small", "east")
  assert(helper and not helper.prototype.selectable_in_game,
    "The helper lamp is selectable in-game")
  assert(helper and #helper.prototype.collision_mask.layers == 0,
    "The helper lamp has a collision mask")
  anchor.destroy({raise_destroy = true})
  assert(count_helpers(surface, position, "small") == 0,
    "Destroying the anchor left an orphaned helper lamp")


  -- All four tier prototypes must use the same native directional placement model.
  for index, tier in ipairs({"medium", "large", "huge"}) do
    local tier_item = "pylights-" .. tier .. "-rotation-test-item"
    local tier_position = {132 + index * 12, 112}

    create_chunks(surface, tier_position)
    player.cursor_stack.clear()
    assert(player.cursor_stack.set_stack({name = tier_item, count = 1}))

    assert(player.can_build_from_cursor({
      position = tier_position,
      direction = defines.direction.west
    }), "The " .. tier .. " directional test item cannot be built")

    player.build_from_cursor({
      position = tier_position,
      direction = defines.direction.west
    })

    local tier_anchor = assert(find_anchor(surface, tier_position, tier),
      "The " .. tier .. " rotatable anchor was not placed")
    assert(tier_anchor.supports_direction,
      "The " .. tier .. " anchor does not support direction")
    assert(tier_anchor.direction == defines.direction.west,
      "The " .. tier .. " anchor lost its placement direction")
    assert(find_helper(surface, tier_position, tier, "west"),
      "The " .. tier .. " west-facing helper was not created")

    assert(tier_anchor.rotate({by_player = player}),
      "The " .. tier .. " anchor refused rotation")
    assert(tier_anchor.direction == defines.direction.north,
      "The " .. tier .. " anchor did not rotate west to north")
    assert(find_helper(surface, tier_position, tier, "north"),
      "The " .. tier .. " north-facing helper was not created")
    assert(count_helpers(surface, tier_position, tier) == 1,
      "The " .. tier .. " anchor has duplicate helper lamps")

    tier_anchor.destroy({raise_destroy = true})
    assert(count_helpers(surface, tier_position, tier) == 0,
      "Destroying the " .. tier .. " anchor left an orphaned helper")
  end

  player.cursor_stack.clear()
end

return tests
