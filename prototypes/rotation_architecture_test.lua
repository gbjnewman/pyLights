-- Experimental proof of concept for native floodlight placement rotation.
-- These prototypes are isolated from the production items.

local directions = {
  {name = "north", rotation_shift = 0, shift_x = 0, shift_y = -1},
  {name = "east", rotation_shift = 0.25, shift_x = 1, shift_y = 0},
  {name = "south", rotation_shift = 0.5, shift_x = 0, shift_y = 1},
  {name = "west", rotation_shift = 0.75, shift_x = -1, shift_y = 0}
}

local tiers = {
  {name = "small", footprint = 1, scale = 0.5, beam_scale = 2.5, power = "5kW", health = 100},
  {name = "medium", footprint = 2, scale = 0.75, beam_scale = 5, power = "20kW", health = 150},
  {name = "large", footprint = 3, scale = 1, beam_scale = 7.5, power = "45kW", health = 200},
  {name = "huge", footprint = 4, scale = 1.25, beam_scale = 10, power = "110kW", health = 300}
}

local function make_off_sprite(tier, direction)
  local path = "__pylights__/graphics/entity/floodlight/" .. tier.name .. "/" .. direction.name

  return {
    layers = {
      {
        filename = path .. "-off.png",
        priority = "high",
        width = 256,
        height = 256,
        scale = tier.scale
      },
      {
        filename = path .. "-shadow.png",
        priority = "high",
        width = 256,
        height = 256,
        draw_as_shadow = true,
        scale = tier.scale
      }
    }
  }
end

local function make_on_sprite(tier, direction)
  return {
    filename = "__pylights__/graphics/entity/floodlight/"
      .. tier.name .. "/" .. direction.name .. "-on.png",
    priority = "high",
    width = 256,
    height = 256,
    scale = tier.scale
  }
end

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

local prototypes = {}

for _, tier in ipairs(tiers) do
  local item_name = "pylights-" .. tier.name .. "-rotation-test-item"
  local anchor_name = "pylights-" .. tier.name .. "-rotation-test-anchor"
  local half_size = tier.footprint / 2
  local collision_half_size = half_size - 0.1
  local picture = {}

  for _, direction in ipairs(directions) do
    picture[direction.name] = make_off_sprite(tier, direction)

    table.insert(prototypes, {
      type = "lamp",
      name = "pylights-" .. tier.name .. "-rotation-test-lamp-" .. direction.name,
      icon = "__pylights__/graphics/icons/floodlight-" .. tier.name .. ".png",
      icon_size = 256,
      flags = {"not-blueprintable", "not-deconstructable"},
      selectable_in_game = false,
      is_military_target = false,
      collision_box = {{-0.01, -0.01}, {0.01, 0.01}},
      selection_box = {{0, 0}, {0, 0}},
      collision_mask = {layers = {}},
      max_health = 1,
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
      picture_on = make_on_sprite(tier, direction),
      light = {
        type = "oriented",
        picture = make_light_cone(tier.beam_scale),
        rotation_shift = direction.rotation_shift,
        shift = {
          direction.shift_x * half_size,
          direction.shift_y * half_size
        },
        size = 2,
        intensity = 1,
        color = {r = 1, g = 0.97, b = 0.9}
      }
    })
  end

  table.insert(prototypes, {
    type = "simple-entity-with-owner",
    name = anchor_name,
    icon = "__pylights__/graphics/icons/floodlight-" .. tier.name .. ".png",
    icon_size = 256,
    flags = {"placeable-player", "player-creation"},
    render_layer = "object",
    secondary_draw_order = -1,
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
    picture = picture,
    random_variation_on_create = false
  })

  table.insert(prototypes, {
    type = "item",
    name = item_name,
    icon = "__pylights__/graphics/icons/floodlight-" .. tier.name .. ".png",
    icon_size = 256,
    hidden = true,
    hidden_in_factoriopedia = true,
    stack_size = 1,
    place_result = anchor_name
  })
end

data:extend(prototypes)
