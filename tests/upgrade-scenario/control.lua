local tiers = {"small", "medium", "large", "huge"}
local directions = {
  {name = "north", value = defines.direction.north},
  {name = "east", value = defines.direction.east},
  {name = "south", value = defines.direction.south},
  {name = "west", value = defines.direction.west}
}

local function set_researched(force, highest)
  for index = 1, #tiers do
    force.technologies["pylights-floodlighting-" .. index].researched = index <= highest
  end
end

local function verify_research(force, highest)
  for index, tier in ipairs(tiers) do
    local tech = assert(force.technologies["pylights-floodlighting-" .. index])
    assert(tech.researched == (index <= highest),
      "Research did not survive the upgrade: " .. force.name .. " / " .. tier)
    assert(force.recipes["pylights-" .. tier].enabled == (index <= highest),
      "Recipe unlock did not survive the upgrade: " .. force.name .. " / " .. tier)
  end
end

local function create_legacy_floodlights(surface, force)
  surface.request_to_generate_chunks({0, 96}, 2)
  surface.force_generate_chunk_requests()

  for index, tier in ipairs(tiers) do
    local direction = directions[index]
    local position = {16 * index, 96}
    local anchor = assert(surface.create_entity({
      name = "pylights-" .. tier .. "-anchor",
      position = position,
      direction = direction.value,
      force = force,
      snap_to_grid = false
    }), "Could not create the legacy " .. tier .. " floodlight in the baseline save")

    script.raise_script_built({entity = anchor})
    local record = assert(storage.pylights.anchors[anchor.unit_number],
      "The baseline did not register the legacy " .. tier .. " floodlight")
    assert(record.helper and record.helper.valid,
      "The baseline did not create the legacy " .. tier .. " lamp helper")

    record.always_on = true
    record.helper.always_on = true
  end
end

local function verify_legacy_floodlights(surface, force)
  for index, tier in ipairs(tiers) do
    local direction = directions[index]
    local position = {16 * index, 96}
    local anchors = surface.find_entities_filtered({
      name = "pylights-" .. tier .. "-anchor",
      position = position,
      force = force
    })
    local anchor = assert(anchors[1],
      "The placed legacy " .. tier .. " floodlight did not survive the upgrade")
    assert(anchor.direction == direction.value,
      "The legacy " .. tier .. " floodlight changed direction")

    local state = assert(storage.pylights and storage.pylights.anchors,
      "The legacy floodlight storage was lost during the upgrade")
    local record = assert(state[anchor.unit_number],
      "The legacy " .. tier .. " floodlight lost its saved state")
    local helper = assert(record.helper and record.helper.valid,
      "The legacy " .. tier .. " floodlight lost its lamp helper")
    assert(helper.name == "pylights-" .. tier .. "-lamp-" .. direction.name,
      "The legacy " .. tier .. " floodlight helper changed direction")
    assert(record.always_on and helper.always_on,
      "The legacy " .. tier .. " floodlight lost its Always on setting")
    assert(helper.position.x == anchor.position.x and helper.position.y == anchor.position.y,
      "The legacy " .. tier .. " floodlight helper moved during the upgrade")
  end
end

script.on_nth_tick(1, function()
  if script.test_arg == "pylights-upgrade" then
    verify_research(game.forces["upgrade-none"], 0)
    verify_research(game.forces["upgrade-small"], 1)
    verify_research(game.forces["upgrade-largest"], 4)
    verify_legacy_floodlights(game.surfaces["nauvis"], game.forces["upgrade-largest"])
    log("pyLights save upgrade passed")
    script.finish_test(true)
  elseif not storage.saved then
    local none = game.create_force("upgrade-none")
    local small = game.create_force("upgrade-small")
    local largest = game.create_force("upgrade-largest")

    set_researched(small, 1)
    set_researched(largest, 4)

    assert(not none.recipes["pylights-small"].enabled)
    assert(small.recipes["pylights-small"].enabled)
    assert(not small.recipes["pylights-medium"].enabled)
    assert(largest.recipes["pylights-huge"].enabled)

    create_legacy_floodlights(game.surfaces["nauvis"], largest)
    storage.saved = true
    game.server_save("pylights-upgrade")
  end
end)
