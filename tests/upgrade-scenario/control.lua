local tiers = {"small", "medium", "large", "huge"}
local function verify(force, highest)
  for index, tier in ipairs(tiers) do
    local tech = assert(force.technologies["pylights-floodlighting-" .. index])
    assert(tech.researched == (index <= highest), "Research did not migrate: " .. force.name .. " / " .. tier)
    assert(force.recipes["pylights-" .. tier].enabled == (index <= highest),
      "Recipe did not migrate: " .. force.name .. " / " .. tier)
  end
end

script.on_nth_tick(1, function()
  if script.test_arg == "pylights-upgrade" then
    verify(game.forces["upgrade-none"], 0)
    verify(game.forces["upgrade-small"], 1)
    verify(game.forces["upgrade-largest"], 4)
    log("pyLights actual v0.1.14 save upgrade passed")
    script.finish_test(true)
  elseif not storage.saved then
    local none = game.create_force("upgrade-none")
    local small = game.create_force("upgrade-small")
    local largest = game.create_force("upgrade-largest")
    small.technologies["electric-energy-distribution-1"].researched = true
    local technology = largest.technologies["electric-energy-distribution-4"]
      or largest.technologies["electric-energy-distribution-2"]
    technology.researched = true
    assert(small.recipes["pylights-small"].enabled)
    assert(largest.recipes["pylights-huge"].enabled)
    assert(not none.recipes["pylights-small"].enabled)
    storage.saved = true
    game.server_save("pylights-upgrade")
  end
end)
