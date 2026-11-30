-- Temporary diagnostic prototypes for the directional-light investigation.
-- Each variant changes one LightDefinition property while keeping the vanilla
-- character's oriented flashlight as the known-good baseline.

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

local diagnostic_lights = {
  {name = "pylights-test-cone", size = 2, picture_scale = 2},
  {name = "pylights-test-size-8", size = 8, picture_scale = 2},
  {name = "pylights-test-size-16", size = 16, picture_scale = 2},
  {name = "pylights-test-size-32", size = 32, picture_scale = 2},
  {name = "pylights-test-size-75", size = 75, picture_scale = 2},
  {name = "pylights-test-scale-4", size = 2, picture_scale = 4},
  {name = "pylights-test-scale-6", size = 2, picture_scale = 6},
  {name = "pylights-test-scale-8", size = 2, picture_scale = 8},
  {name = "pylights-test-scale-10", size = 2, picture_scale = 10},
  {name = "pylights-test-shift-zero", size = 2, picture_scale = 10, shift = {0, 0}}
}

local prototypes = {}

for _, diagnostic in ipairs(diagnostic_lights) do
  local light = table.deepcopy(directional_light)

  -- Keep the vanilla light's orientation, offset, intensity and colour.
  -- Only size or picture scale changes between diagnostic variants.
  light.minimum_darkness = 0
  light.size = diagnostic.size
  light.picture.scale = diagnostic.picture_scale

  if diagnostic.shift then
    light.shift = diagnostic.shift
  end

  local lamp = table.deepcopy(data.raw.lamp["small-lamp"])
  lamp.name = diagnostic.name
  lamp.hidden = true
  lamp.hidden_in_factoriopedia = true
  lamp.minable = {
    mining_time = 0.1,
    result = "pylights-small"
  }
  lamp.energy_source = {
    type = "void"
  }
  lamp.energy_usage_per_tick = "1W"
  lamp.always_on = true
  lamp.light = light
  lamp.light_when_colored = nil

  table.insert(prototypes, lamp)
end

data:extend(prototypes)
