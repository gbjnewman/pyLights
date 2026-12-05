local floodlight_icon_size = 256
local directional_light_size = 2
local cone_picture_size = 200
local pixels_per_tile = 32
local cone_tip_fade_overlap = 0.5
local legacy_anchor_power_watts = 1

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
    south_beam_shift_x = 0.25,
    recipe_time = 10,
    stack_size = 20,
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
    south_beam_shift_x = 0.375,
    recipe_time = 15,
    stack_size = 10,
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
    south_beam_shift_x = 0.5,
    recipe_time = 20,
    stack_size = 5,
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
  -- The cone texture's small horizontal asymmetry reverses when rotated 180°.
  -- Apply mirrored corrections to the north and south facings only.
  local directional_shift_x = 0
  if direction.name == "north" then
    directional_shift_x = tier.north_beam_shift_x or 0
  elseif direction.name == "south" then
    directional_shift_x = tier.south_beam_shift_x or 0
  end

  -- Align the visible cone, not the nominal edge of its texture. The
  -- screenshots show the cone fades in over its first few tiles, with
  -- the dark gap proportional to beam scale. Overlap that fade with the
  -- lamp head by 0.5 tiles per unit of scale.
  local centre_offset =
    (cone_picture_size / pixels_per_tile - cone_tip_fade_overlap) * tier.beam_scale

  local head_shift = {
    head[1] * sprite_to_tiles,
    head[2] * sprite_to_tiles
  }

  -- Scale the local glow with the rendered lamp artwork:
  -- Small 6, Medium 9, Large 12, Huge 15.
  -- Leave minimum_darkness unset so Always on also keeps this glow active by day.
  local local_glow = {
    type = "basic",
    shift = head_shift,
    size = 24 * tier.lamp_picture_scale,
    intensity = 0.4,
    color = {r = 1, g = 1, b = 1}
  }

  local directional_beam = {
    type = "oriented",
    picture = make_light_cone(tier.beam_scale),
    rotation_shift = direction.rotation_shift,
    shift = {
      direction.forward[1] * centre_offset + head[1] * sprite_to_tiles + directional_shift_x,
      direction.forward[2] * centre_offset + head[2] * sprite_to_tiles
    },
    size = directional_light_size,
    intensity = 1.0,
    color = {r = 1, g = 0.97, b = 0.9}
  }

  return {local_glow, directional_beam}
end

local function make_collision_box(tier)
  local half_size = tier.footprint / 2 - 0.1

  return {
    {-half_size, -half_size},
    {half_size, half_size}
  }
end

local function make_selection_box(tier)
  local half_size = tier.footprint / 2

  return {
    {-half_size, -half_size},
    {half_size, half_size}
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
    collision_box = make_collision_box(tier),
    selection_box = make_selection_box(tier),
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

-- Single-entity implementation for every tier. LampPrototype supplies native
-- power accounting, darkness switching and lighting. Factorio lamps are not
-- rotatable, so each cardinal direction has its own prototype; the runtime
-- Rotate input swaps between these variants.
local function make_native_lamp_prototype(tier, direction, item_name, icon)
  return {
    type = "lamp",
    name = item_name .. "-native-" .. direction.name,
    icon = icon,
    icon_size = floodlight_icon_size,
    flags = {"placeable-player", "player-creation", "get-by-unit-number"},
    is_military_target = false,
    max_health = tier.health,
    collision_box = make_collision_box(tier),
    selection_box = make_selection_box(tier),
    build_grid_size = tier.footprint % 2 == 0 and 2 or 1,
    tile_width = tier.footprint == 4 and 4 or nil,
    tile_height = tier.footprint == 4 and 4 or nil,
    minable = {
      mining_time = 0.2,
      result = item_name
    },
    placeable_by = {item = item_name, count = 1},
    fast_replaceable_group = item_name .. "-native-floodlight",
    energy_source = {
      type = "electric",
      usage_priority = "lamp"
    },
    energy_usage_per_tick = tier.power,
    darkness_for_all_lamps_on = 0.5,
    darkness_for_all_lamps_off = 0.3,
    always_on = false,
    picture_off = make_picture_off(tier, direction),
    picture_on = make_picture_on(tier, direction),
    light = make_helper_light(tier, direction),
    render_layer = "object",
    secondary_draw_order = 0
  }
end

local function make_legacy_anchor_prototype(tier, item_name, icon)
  return {
    type = "simple-entity-with-owner",
    name = item_name .. "-anchor",
    icon = icon,
    icon_size = floodlight_icon_size,
    flags = {"placeable-player", "player-creation"},
    is_military_target = false,
    max_health = tier.health,
    collision_box = make_collision_box(tier),
    selection_box = make_selection_box(tier),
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

local function make_anchor_prototype(tier, item_name, icon, energy_usage, buffer_capacity)
  return {
    type = "electric-energy-interface",
    name = item_name .. "-anchor-electric",
    icon = icon,
    icon_size = floodlight_icon_size,
    flags = {"placeable-player", "player-creation"},
    is_military_target = false,
    max_health = tier.health,
    collision_box = make_collision_box(tier),
    selection_box = make_selection_box(tier),
    build_grid_size = tier.footprint % 2 == 0 and 2 or 1,
    tile_width = tier.footprint == 4 and 4 or nil,
    tile_height = tier.footprint == 4 and 4 or nil,
    minable = {
      mining_time = 0.2,
      result = item_name
    },
    placeable_by = {item = item_name, count = 1},
    pictures = make_anchor_picture(tier),
    energy_source = {
      type = "electric",
      usage_priority = "secondary-input",
      buffer_capacity = buffer_capacity,
      render_no_power_icon = false,
      render_no_network_icon = false
    },
    energy_usage = energy_usage,
    gui_mode = "none",
    render_layer = "object"
  }
end

local prototypes = {}

for _, tier in ipairs(tiers) do
  local item_name = "pylights-" .. tier.name
  local anchor_name = item_name .. "-anchor-electric"
  local icon = "__pylights__/graphics/icons/floodlight-" .. tier.name .. ".png"

  for _, direction in ipairs(directions) do
    table.insert(prototypes, make_helper_prototype(tier, direction, icon))
  end

  table.insert(prototypes, make_legacy_anchor_prototype(tier, item_name, icon))
  table.insert(prototypes, make_anchor_prototype(
    tier, item_name, icon, legacy_anchor_power_watts .. "W", "1J"))

  -- The proxy needs enough stored energy to sustain its rated load. A one-second
  -- buffer avoids the 60 W-per-joule cap imposed by the old 1 J buffer.
  local placement_buffer_capacity = tier.power:gsub("W$", "J")
  local placement_anchor = make_anchor_prototype(
    tier, item_name, icon, tier.power, placement_buffer_capacity)
  placement_anchor.name = item_name .. "-native-placement-anchor"
  placement_anchor.fast_replaceable_group = item_name .. "-native-floodlight"
  local place_result = placement_anchor.name
  table.insert(prototypes, placement_anchor)

  for _, direction in ipairs(directions) do
    table.insert(prototypes,
      make_native_lamp_prototype(tier, direction, item_name, icon))
  end

  table.insert(prototypes, {
    type = "item",
    name = item_name,
    icon = icon,
    icon_size = floodlight_icon_size,
    subgroup = "circuit-network",
    order = "a[light]-b[pylights]-" .. tier.order,
    place_result = place_result,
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

-- Lamps cannot be rotated by Factorio itself. Intercept the normal controls
-- only when a placed native floodlight is selected. Cursor placement remains
-- the rotatable electric interface proxy.
table.insert(prototypes, {
  type = "custom-input",
  name = "pylights-rotate-native-lamp",
  key_sequence = "",
  linked_game_control = "rotate",
  action = "lua",
  consuming = "none"
})

table.insert(prototypes, {
  type = "custom-input",
  name = "pylights-reverse-rotate-native-lamp",
  key_sequence = "",
  linked_game_control = "reverse-rotate",
  action = "lua",
  consuming = "none"
})

data:extend(prototypes)
