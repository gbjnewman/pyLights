local directional_light_size = 2

local function make_light_cone(scale)
  return {
    filename = "__core__/graphics/light-cone.png",
    priority = "extra-high",
    flags = {"light"},
    width = 200,
    height = 200,
    scale = scale
  }
end

local directions = {
  {name = "north", rotation_shift = 0, shift_x = 0, shift_y = -1},
  {name = "east", rotation_shift = 0.25, shift_x = 1, shift_y = 0},
  {name = "south", rotation_shift = 0.5, shift_x = 0, shift_y = 1},
  {name = "west", rotation_shift = 0.75, shift_x = -1, shift_y = 0}
}

local pyanodons_materials_available =
  data.raw.item["stainless-steel"] ~= nil
  and data.raw.item["nexelit-plate"] ~= nil
  and data.raw.item["refined-concrete"] ~= nil
  and data.raw.item["advanced-circuit"] ~= nil

local tiers = {
  {
    name = "small",
    order = "a",
    footprint = 1,
    beam_scale = 2.5,
    power = "5kW",
    health = 100,
    lamp_picture_scale = 0.5,
    recipe_time = 5,
    stack_size = 50,
    technology = "electric-energy-distribution-1",
    fallback_technology = "lamp",
    ingredients = {
      {type = "item", name = "steel-plate", amount = 8},
      {type = "item", name = "iron-gear-wheel", amount = 5},
      {type = "item", name = "electronic-circuit", amount = 5},
      {type = "item", name = "copper-cable", amount = 10}
    }
  },
  {
    name = "medium",
    order = "b",
    footprint = 2,
    beam_scale = 5,
    power = "20kW",
    health = 150,
    lamp_picture_scale = 0.75,
    recipe_time = 10,
    stack_size = 20,
    technology = "electric-energy-distribution-2",
    fallback_technology = "electric-energy-distribution-1",
    ingredients = {
      {type = "item", name = "steel-plate", amount = 16},
      {type = "item", name = "iron-gear-wheel", amount = 10},
      {type = "item", name = "electronic-circuit", amount = 10},
      {type = "item", name = "copper-cable", amount = 20}
    }
  },
  {
    name = "large",
    order = "c",
    footprint = 3,
    beam_scale = 7.5,
    power = "45kW",
    health = 200,
    lamp_picture_scale = 1,
    recipe_time = 15,
    stack_size = 10,
    technology = "electric-energy-distribution-3",
    fallback_technology = "electric-energy-distribution-2",
    ingredients = pyanodons_materials_available and {
      {type = "item", name = "refined-concrete", amount = 10},
      {type = "item", name = "stainless-steel", amount = 8},
      {type = "item", name = "nexelit-plate", amount = 5},
      {type = "item", name = "advanced-circuit", amount = 5}
    } or {
      {type = "item", name = "steel-plate", amount = 32},
      {type = "item", name = "iron-gear-wheel", amount = 20},
      {type = "item", name = "advanced-circuit", amount = 10},
      {type = "item", name = "copper-cable", amount = 40}
    }
  },
  {
    name = "huge",
    order = "d",
    footprint = 4,
    beam_scale = 10,
    power = "110kW",
    health = 300,
    lamp_picture_scale = 1.25,
    recipe_time = 20,
    stack_size = 5,
    technology = "electric-energy-distribution-4",
    fallback_technology = "electric-energy-distribution-2",
    ingredients = pyanodons_materials_available and {
      {type = "item", name = "refined-concrete", amount = 20},
      {type = "item", name = "stainless-steel", amount = 20},
      {type = "item", name = "nexelit-plate", amount = 15},
      {type = "item", name = "advanced-circuit", amount = 10}
    } or {
      {type = "item", name = "steel-plate", amount = 64},
      {type = "item", name = "iron-gear-wheel", amount = 40},
      {type = "item", name = "processing-unit", amount = 20},
      {type = "item", name = "copper-cable", amount = 80}
    }
  }
}

local function make_picture_off(scale, tier_name, direction_name)
  if tier_name == "huge" and direction_name == "north" then
    return {
      layers = {
        {
          filename = "__pylights__/graphics/entity/floodlight/huge-north-off.png",
          priority = "high",
          width = 256,
          height = 256,
          shift = util.by_pixel(0, 0),
          scale = 0.5
        },
        {
          filename = "__pylights__/graphics/entity/floodlight/huge-north-shadow.png",
          priority = "high",
          width = 256,
          height = 256,
          shift = util.by_pixel(0, 0),
          draw_as_shadow = true,
          scale = 0.5
        }
      }
    }
  end

  return {
    layers = {
      {
        filename = "__base__/graphics/entity/small-lamp/lamp.png",
        priority = "high",
        width = 83,
        height = 70,
        shift = util.by_pixel(0.25, 3),
        scale = scale
      },
      {
        filename = "__base__/graphics/entity/small-lamp/lamp-shadow.png",
        priority = "high",
        width = 76,
        height = 47,
        shift = util.by_pixel(4, 4.75),
        draw_as_shadow = true,
        scale = scale
      }
    }
  }
end

local function make_picture_on(scale, tier_name, direction_name)
  if tier_name == "huge" and direction_name == "north" then
    return {
      filename = "__pylights__/graphics/entity/floodlight/huge-north-on.png",
      priority = "high",
      width = 256,
      height = 256,
      shift = util.by_pixel(0, 0),
      scale = 0.5
    }
  end

  return {
    filename = "__base__/graphics/entity/small-lamp/lamp-light.png",
    priority = "high",
    width = 90,
    height = 78,
    shift = util.by_pixel(0, -7),
    scale = scale
  }
end

local function unlock_recipe(recipe, technology_name, fallback_technology_name)
  local technology = data.raw.technology[technology_name]

  if not technology then
    technology = data.raw.technology[fallback_technology_name]
  end

  if technology then
    technology.effects = technology.effects or {}
    table.insert(technology.effects, {
      type = "unlock-recipe",
      recipe = recipe.name
    })
  else
    recipe.enabled = true
  end
end

local prototypes = {}

for _, tier in ipairs(tiers) do
  local item_name = "pylights-" .. tier.name
  local floodlight_icon = "__pylights__/graphics/icons/floodlight-" .. tier.name .. ".png"
  local collision_half_size = (tier.footprint / 2) - 0.1
  local selection_half_size = tier.footprint / 2
  local build_grid_size = tier.footprint % 2 == 0 and 2 or 1

  local light_cone = make_light_cone(tier.beam_scale)

  for _, direction in ipairs(directions) do
    local picture_off = make_picture_off(tier.lamp_picture_scale, tier.name, direction.name)
    local picture_on = make_picture_on(tier.lamp_picture_scale, tier.name, direction.name)
    local entity_name = item_name .. "-" .. direction.name

    table.insert(prototypes, {
      type = "lamp",
      name = entity_name,
      hidden = direction.name ~= "north",
      hidden_in_factoriopedia = direction.name ~= "north",
      icon = floodlight_icon,
      icon_size = 64,
      flags = {"placeable-player", "player-creation"},
      minable = {
        mining_time = 0.2,
        result = item_name
      },
      max_health = tier.health,
      collision_box = {
        {-collision_half_size, -collision_half_size},
        {collision_half_size, collision_half_size}
      },
      selection_box = {
        {-selection_half_size, -selection_half_size},
        {selection_half_size, selection_half_size}
      },
      build_grid_size = build_grid_size,
      placeable_by = {item = item_name, count = 1},
      energy_source = {
        type = "electric",
        usage_priority = "lamp"
      },
      energy_usage_per_tick = tier.power,
      darkness_for_all_lamps_on = 0.5,
      darkness_for_all_lamps_off = 0.3,
      always_on = false,
      picture_off = table.deepcopy(picture_off),
      picture_on = table.deepcopy(picture_on),
      light = {
        type = "oriented",
        picture = table.deepcopy(light_cone),
        rotation_shift = direction.rotation_shift,
        shift = {
          direction.shift_x * tier.footprint / 2,
          direction.shift_y * tier.footprint / 2
        },
        size = directional_light_size,
        intensity = 1.0,
        color = {r = 1, g = 0.97, b = 0.9}
      }
    })
  end

  table.insert(prototypes, {
    type = "item",
    name = item_name,
    icon = floodlight_icon,
    icon_size = 64,
    subgroup = "circuit-network",
    order = "a[light]-b[pylights]-" .. tier.order,
    place_result = item_name .. "-north",
    stack_size = tier.stack_size
  })

  local recipe = {
    type = "recipe",
    name = item_name,
    icon = floodlight_icon,
    icon_size = 64,
    enabled = false,
    energy_required = tier.recipe_time,
    ingredients = tier.ingredients,
    results = {
      {type = "item", name = item_name, amount = 1}
    }
  }

  unlock_recipe(recipe, tier.technology, tier.fallback_technology)
  table.insert(prototypes, recipe)
end

data:extend(prototypes)
