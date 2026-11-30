local floodlight_name = "pylights-floodlight"
local floodlight_icon = "__base__/graphics/icons/small-lamp.png"

local floodlight_picture = {
  layers = {
    {
      filename = "__base__/graphics/entity/small-lamp/lamp.png",
      priority = "high",
      width = 83,
      height = 70,
      shift = util.by_pixel(0.25, 3),
      scale = 0.75
    },
    {
      filename = "__base__/graphics/entity/small-lamp/lamp-shadow.png",
      priority = "high",
      width = 76,
      height = 47,
      shift = util.by_pixel(4, 4.75),
      draw_as_shadow = true,
      scale = 0.75
    }
  }
}

data:extend({
  {
    type = "electric-energy-interface",
    name = floodlight_name,
    icon = floodlight_icon,
    icon_size = 64,
    flags = {"placeable-player", "player-creation"},
    minable = {
      mining_time = 0.2,
      result = floodlight_name
    },
    max_health = 150,
    collision_box = {{-0.4, -0.4}, {0.4, 0.4}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    fast_replaceable_group = floodlight_name,
    energy_source = {
      type = "electric",
      buffer_capacity = "20kJ",
      usage_priority = "secondary-input",
      drain = "0W"
    },
    energy_usage = "20kW",
    energy_production = "0W",
    gui_mode = "none",
    pictures = {
      north = table.deepcopy(floodlight_picture),
      east = table.deepcopy(floodlight_picture),
      south = table.deepcopy(floodlight_picture),
      west = table.deepcopy(floodlight_picture)
    },
    light = {
      type = "oriented",
      minimum_darkness = 0.1,
      picture = {
        filename = "__core__/graphics/light-cone.png",
        priority = "extra-high",
        flags = {"light"},
        width = 200,
        height = 200,
        scale = 2
      },
      shift = {0, -1.2},
      size = 24,
      intensity = 0.8,
      color = {r = 1, g = 0.97, b = 0.9}
    }
  },
  {
    type = "item",
    name = floodlight_name,
    icon = floodlight_icon,
    icon_size = 64,
    subgroup = "circuit-network",
    order = "a[light]-b[pylights-floodlight]",
    place_result = floodlight_name,
    stack_size = 20
  },
  {
    type = "recipe",
    name = floodlight_name,
    enabled = false,
    energy_required = 5,
    ingredients = {
      {type = "item", name = "steel-plate", amount = 8},
      {type = "item", name = "iron-gear-wheel", amount = 5},
      {type = "item", name = "electronic-circuit", amount = 5},
      {type = "item", name = "copper-cable", amount = 10}
    },
    results = {
      {type = "item", name = floodlight_name, amount = 1}
    }
  }
})

local power_distribution_technology = data.raw.technology["electric-energy-distribution-1"]

if power_distribution_technology then
  power_distribution_technology.effects = power_distribution_technology.effects or {}
  table.insert(power_distribution_technology.effects, {
    type = "unlock-recipe",
    recipe = floodlight_name
  })
else
  data.raw.recipe[floodlight_name].enabled = true
end
