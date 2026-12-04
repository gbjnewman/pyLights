-- Temporary diagnostic mod. These prototypes are not part of pyLights itself.
-- It compares two electric-energy-interface modes with a native LampPrototype.

local tiers = {"small", "medium", "large", "huge"}
local prototypes = {}

local function make_test_item(name, icon, icon_size, localised_name, place_result, order)
  return {
    type = "item",
    name = name,
    icon = icon,
    icon_size = icon_size,
    subgroup = "other",
    order = order,
    stack_size = 1,
    place_result = place_result,
    hidden = true,
    localised_name = localised_name
  }
end

for _, tier in ipairs(tiers) do
  local item_name = "pylights-" .. tier
  local anchor = data.raw["simple-entity-with-owner"][item_name .. "-anchor"]
  local lamp_source = data.raw.lamp[item_name .. "-lamp-north"]

  assert(anchor, "Missing pyLights anchor prototype: " .. item_name)
  assert(lamp_source, "Missing pyLights lamp prototype: " .. item_name)

  local variants = {
    {
      suffix = "interface-secondary",
      label = "Electric interface (secondary input)",
      usage_priority = "secondary-input"
    },
    {
      suffix = "interface-dynamic",
      label = "Electric interface (dynamic)",
      usage_priority = "dynamic"
    }
  }

  for index, variant in ipairs(variants) do
    local entity_name = "pylights-preview-" .. variant.suffix .. "-" .. tier
    local test_item_name = entity_name .. "-item"

    local entity = table.deepcopy(anchor)
    entity.type = "electric-energy-interface"
    entity.name = entity_name
    entity.picture = nil
    entity.pictures = table.deepcopy(anchor.picture)
    entity.energy_source = {
      type = "electric",
      usage_priority = variant.usage_priority,
      buffer_capacity = "1J",
      render_no_power_icon = false,
      render_no_network_icon = false
    }
    entity.energy_usage = "1W"
    entity.gui_mode = "none"
    entity.minable = {mining_time = 0.2, result = test_item_name}
    entity.placeable_by = {item = test_item_name, count = 1}
    entity.localised_name = {"", "Preview test: ", variant.label, " (", tier, ")"}

    table.insert(prototypes, entity)
    table.insert(prototypes, make_test_item(
      test_item_name,
      anchor.icon,
      anchor.icon_size,
      {"", "Preview test: ", variant.label, " (", tier, ")"},
      entity_name,
      "z[pylights-preview]-" .. tier .. "-" .. index
    ))
  end

  local lamp_entity_name = "pylights-preview-lamp-" .. tier
  local lamp_item_name = lamp_entity_name .. "-item"
  local lamp = table.deepcopy(lamp_source)

  lamp.name = lamp_entity_name
  lamp.flags = {"placeable-player", "player-creation"}
  lamp.selectable_in_game = true
  lamp.allow_copy_paste = false
  lamp.max_health = anchor.max_health
  lamp.collision_box = table.deepcopy(anchor.collision_box)
  lamp.selection_box = table.deepcopy(anchor.selection_box)
  lamp.collision_mask = {layers = {}}
  lamp.energy_source = {
    type = "electric",
    usage_priority = "lamp"
  }
  lamp.energy_usage_per_tick = "1W"
  lamp.picture_off = table.deepcopy(anchor.picture.north)
  lamp.picture_on = table.deepcopy(anchor.picture.north)
  lamp.light = nil
  lamp.light_when_colored = nil
  lamp.glow_size = 0
  lamp.glow_color_intensity = 0
  lamp.always_on = false
  lamp.minable = {mining_time = 0.2, result = lamp_item_name}
  lamp.placeable_by = {item = lamp_item_name, count = 1}
  lamp.localised_name = {"", "Preview test: native lamp (", tier, ")"}

  table.insert(prototypes, lamp)
  table.insert(prototypes, make_test_item(
    lamp_item_name,
    anchor.icon,
    anchor.icon_size,
    {"", "Preview test: native lamp (", tier, ")"},
    lamp_entity_name,
    "z[pylights-preview]-" .. tier .. "-3"
  ))
end

data:extend(prototypes)
