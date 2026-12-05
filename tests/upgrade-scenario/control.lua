local tiers = {"small", "medium", "large", "huge"}

local function set_researched(force, highest)
  for index = 1, #tiers do
    force.technologies["pylights-floodlighting-" .. index].researched = index <= highest
  end
end

local function verify(force, highest)
  for index, tier in ipairs(tiers) do
    local tech = assert(force.technologies["pylights-floodlighting-" .. index])
    assert(tech.researched == (index <= highest),
      "Research did not survive the upgrade: " .. force.name .. " / " .. tier)
    assert(force.recipes["pylights-" .. tier].enabled == (index <= highest),
      "Recipe unlock did not survive the upgrade: " .. force.name .. " / " .. tier)
  end
end

script.on_nth_tick(1, function()
  if script.test_arg == "pylights-upgrade" then
    verify(game.forces["upgrade-none"], 0)
    verify(game.forces["upgrade-small"], 1)
    verify(game.forces["upgrade-largest"], 4)
    log("pyLights actual v0.1.15 save upgrade passed")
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

    storage.saved = true
    game.server_save("pylights-upgrade")
  end
end)
