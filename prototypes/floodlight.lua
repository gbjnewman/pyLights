local floodlight_icon_size = 256
local directional_light_size = 2
local cone_picture_size = 200
local pixels_per_tile = 32
local cone_tip_fade_overlap = 0.5

local function make_light_cone(scale)
  return {
    filename = "__core__/graphics/light-cone.png",
    priority = "extra-high",
    flags = {"light"},
    width = cone_picture_size,
    height = cone_picture_size,
    scale = scale
  }
end

local directions = {
  {name = "north", rotation_shift = 0, forward = {0, -1}},
  {name = "east", rotation_shift = 0.25, forward = {1, 0}},
  {name = "south", rotation_shift = 0.5, forward = {0, 1}},
  {name = "west", rotation_shift = 0.75, forward = {-1, 0}}
}

local pyanodons_materials_available =
  data.raw.item["stainless-steel"] ~= nil
  and data.raw.item["nexelit-plate"] ~= nil
  and data.raw.item["refined-concrete"] ~= nil
  and data.raw.item["advanced-circuit"] ~= nil

-- Lamp-head offsets relative to the 256px sprite centre, measured from the
-- lit artwork for east, south and west. North is estimated by symmetry
-- because the emitting faces are hidden in that view.
local tiers = {
  {
    name = "small",
    order = "a",
    footprint = 1,
    beam_scale = 2.5,
    power = "5kW",
    health = 100,
    lamp_picture_scale = 0.5,
    lamp_head_pixels = {north = {0, -44}, east = {13, -33}, south = {0, -21}, west = {-13, -32}},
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
    lamp_head_pixels = {north = {0, -55}, east = {12, -45}, south = {0, -35}, west = {-12, -45}},
    north_beam_shift_x = -0.25,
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
    lamp_head_pixels = {north = {0, -47}, east = {10, -37}, south = {0, -29}, west = {-10, -38}},
    north_beam_shift_x = -0.375,
    recipe_time = 15,
    stack_size = 10,
    technology = "electric-energy-distribution-3",
    fallback_technology = "electric-energy-distribution-2",
    ingredients = pyanodons_materials_available and {
      {type = "item", name = "refined-concrete", amount = 10},
      {type = "item", name = "stainless-steel", amount = 8},
      {type = "item", name = "nexelit-plate", amount = 5},
      {type = "item", name = "electronic-circuit", amount = 15}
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
    lamp_head_pixels = {north = {0, -47}, east = {10, -38}, south = {0, -31}, west = {-11, -40}},
    north_beam_shift_x = -0.5,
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
      {type = "item", name = "advanced-circuit", amount = 20},
      {type = "item", name = "copper-cable", amount = 80}
    }
  }
}

local function make_picture_off(tier, direction)
  local base_path = "__pylights__/graphics/entity/floodlight/" .. tier.name .. "/" .. direction.name

  return {
    layers = {
      {
        filename = base_path .. "-off.png",
        priority = "high",
        width = 256,
        height = 256,
        scale = tier.lamp_picture_scale
      },
      {
        filename = base_path .. "-shadow.png",
        priority = "high",
        width = 256,
        height = 256,
        draw_as_shadow = true,
        scale = tier.lamp_picture_scale
      }
    }
  }
end

local function make_picture_on(tier, direction)
  local base_path = "__pylights__/graphics/entity/floodlight/" .. tier.name .. "/" .. direction.name

  return {
    filename = base_path .. "-on.png",
    priority = "high",
    width = 256,
    height = 256,
    scale = tier.lamp_picture_scale
  }
end

local function make_anchor_picture(tier)
  local picture = {}

  for _, direction in ipairs(directions) do
    picture[direction.name] = make_picture_off(tier, direction)
  end

  return picture
end

local function make_helper_light(tier, direction)
  local head = tier.lamp_head_pixels[direction.name]
  local sprite_to_tiles = tier.lamp_picture_scale / pixels_per_tile
  -- In-game north-facing medium, large and huge cones drift to the right.
  -- This calibration leaves the confirmed small and other facings unchanged.
  local north_shift_x = direction.name == "north" and (tier.north_beam_shift_x or 0) or 0

  -- Align the visible cone, not the nominal edge of its texture. The
  -- screenshots show the cone fades in over its first few tiles, with
  -- the dark gap proportional to beam scale. Overlap that fade with the
  -- lamp head by 0.5 tiles per unit of scale.
  local centre_offset =
    (cone_picture_size / pixels_per_tile - cone_tip_fade_overlap) * tier.beam_scale

  return {
    type = "oriented",
    picture = make_light_cone(tier.beam_scale),
    rotation_shift = direction.rotation_shift,
    shift = {
      direction.forward[1] * centre_offset + head[1] * sprite_to_tiles + north_shift_x,
      direction.forward[2] * centre_offset + head[2] * sprite_to_tiles
    },
    size = directional_light_size,
    intensity = 1.0,
    color = {r = 1, g = 0.97, b = 0.9}
  }
end

local function make_helper_prototype(tier, direction, icon)
  return {
    type = "lamp",
    name = "pylights-" .. tier.name .. "-lamp-" .. direction.name,
    icon = icon,
    icon_size = floodlight_icon_size,
    flags = {
      "not-blueprintable",
      "not-deconstructable",
      "not-repairable",
      "not-on-map",
      "not-flammable",
      "not-upgradable",
      "not-in-kill-statistics",
      "not-in-made-in",
      "not-in-mined-by"
    },
    selectable_in_game = false,
    allow_copy_paste = false,
    is_military_target = false,
    max_health = 1,
    collision_box = {{-0.01, -0.01}, {0.01, 0.01}},
    selection_box = {{0, 0}, {0, 0}},
    collision_mask = {layers = {}},
    energy_source = {
      type = "electric",
      usage_priority = "lamp"
    },
    energy_usage_per_tick = tier.power,
    darkness_for_all_lamps_on = 0.5,
    darkness_for_all_lamps_off = 0.3,
    always_on = false,
    picture_off = {
      filename = "__core__/graphics/empty.png",
      priority = "high",
      width = 1,
      height = 1
    },
    picture_on = make_picture_on(tier, direction),
    light = make_helper_light(tier, direction),
    render_layer = "object",
    secondary_draw_order = 0
  }
end

local function make_anchor_prototype(tier, item_name, icon)
  local half_size = tier.footprint / 2
  local collision_half_size = half_size - 0.1

  return {
    type = "simple-entity-with-owner",
    name = item_name .. "-anchor",
    icon = icon,
    icon_size = floodlight_icon_size,
    flags = {"placeable-player", "player-creation"},
    is_military_target = false,
    max_health = tier.health,
    collision_box = {
      {-collision_half_size, -collision_half_size},
      {collision_half_size, collision_half_size}
    },
    selection_box = {
      {-half_size, -half_size},
      {half_size, half_size}
    },
    build_grid_size = tier.footprint % 2 == 0 and 2 or 1,
    tile_width = tier.footprint == 4 and 4 or nil,
    tile_height = tier.footprint == 4 and 4 or nil,
    minable = {
      mining_time = 0.2,
      result = item_name
    },
    placeable_by = {item = item_name, count = 1},
    picture = make_anchor_picture(tier),
    render_layer = "object",
    secondary_draw_order = -1,
    random_variation_on_create = false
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
  local anchor_name = item_name .. "-anchor"
  local icon = "__pylights__/graphics/icons/floodlight-" .. tier.name .. ".png"

  for _, direction in ipairs(directions) do
    table.insert(prototypes, make_helper_prototype(tier, direction, icon))
  end

  table.insert(prototypes, make_anchor_prototype(tier, item_name, icon))

  table.insert(prototypes, {
    type = "item",
    name = item_name,
    icon = icon,
    icon_size = floodlight_icon_size,
    subgroup = "circuit-network",
    order = "a[light]-b[pylights]-" .. tier.order,
    place_result = anchor_name,
    stack_size = tier.stack_size
  })

  local recipe = {
    type = "recipe",
    name = item_name,
    icon = icon,
    icon_size = floodlight_icon_size,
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

table.insert(prototypes, {
  type = "custom-input",
  name = "pylights-open-settings",
  key_sequence = "",
  linked_game_control = "open-gui",
  action = "lua",
  consuming = "none"
})

data:extend(prototypes)
