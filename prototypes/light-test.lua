-- Temporary diagnostic prototype for the directional-light investigation.
-- It uses the vanilla character's oriented flashlight light without its
-- separate ambient light, so the cone can be inspected in isolation.

local character = assert(data.raw.character and data.raw.character.character,
  "The vanilla character prototype is unavailable")

local character_lights = assert(character.light,
  "The vanilla character has no light definitions")

local directional_light

for _, light in pairs(character_lights) do
  if light.type == "oriented" then
    directional_light = table.deepcopy(light)
    break
  end
end

assert(directional_light, "The vanilla character's directional light is unavailable")

-- Keep the vanilla cone geometry, but make the test lamp independent of
-- electrical supply and daylight so it can be inspected anywhere in a save.
directional_light.minimum_darkness = 0

local test_lamp = table.deepcopy(data.raw.lamp["small-lamp"])
test_lamp.name = "pylights-test-cone"
test_lamp.hidden = true
test_lamp.hidden_in_factoriopedia = true
test_lamp.minable = {
  mining_time = 0.1,
  result = "pylights-small"
}
test_lamp.energy_source = {
  type = "void"
}
test_lamp.energy_usage_per_tick = "1W"
test_lamp.always_on = true
test_lamp.light = directional_light
test_lamp.light_when_colored = nil

data:extend({test_lamp})
