local technologies = data.raw.technology
local py_science = technologies["py-science-pack-1"] ~= nil
  and technologies["py-science-pack-2"] ~= nil

local tiers = {
  {
    name = "small",
    prerequisites = {"lamp", "steel-processing", "electronics"},
    py_pack = "py-science-pack-1",
    py_count = 50,
    py_time = 45,
    base_pack = "logistic-science-pack",
    base_count = 40,
    base_time = 30
  },
  {
    name = "medium",
    prerequisites = {"pylights-floodlighting-1"},
    py_pack = "logistic-science-pack",
    py_count = 125,
    py_time = 60,
    base_pack = "chemical-science-pack",
    base_count = 60,
    base_time = 30
  },
  {
    name = "large",
    prerequisites = {"pylights-floodlighting-2"},
    py_pack = "py-science-pack-2",
    py_count = 300,
    py_time = 90,
    base_pack = "chemical-science-pack",
    base_count = 80,
    base_time = 30
  },
  {
    name = "huge",
    prerequisites = {"pylights-floodlighting-3"},
    py_pack = "chemical-science-pack",
    py_count = 350,
    py_time = 120,
    base_pack = "chemical-science-pack",
    base_count = 100,
    base_time = 45
  }
}

-- The recipes already select Py materials when they exist. Match those
-- ingredients, independently of whether Py's extra science packs are present.
for _, ingredient in ipairs(data.raw.recipe["pylights-large"].ingredients) do
  if ingredient.name == "stainless-steel" then
    table.insert(tiers[3].prerequisites, "stainless-steel-mk01")
  elseif ingredient.name == "nexelit-plate" then
    table.insert(tiers[3].prerequisites, "nexelit-mk01")
  elseif ingredient.name == "refined-concrete" then
    table.insert(tiers[3].prerequisites, "concrete")
  elseif ingredient.name == "advanced-circuit" then
    table.insert(tiers[3].prerequisites,
      technologies["basic-electronics"] and "basic-electronics" or "advanced-circuit")
  end
end

table.insert(tiers[4].prerequisites,
  technologies["basic-electronics"] and "basic-electronics" or "advanced-circuit")

local science_packs = py_science and {
  "automation-science-pack",
  "py-science-pack-1",
  "logistic-science-pack",
  "py-science-pack-2",
  "chemical-science-pack"
} or {
  "automation-science-pack",
  "logistic-science-pack",
  "chemical-science-pack"
}

for index, tier in ipairs(tiers) do
  local science_pack = py_science and tier.py_pack or tier.base_pack
  local ingredients = {}

  for _, pack in ipairs(science_packs) do
    table.insert(ingredients, {pack, 1})

    if pack == science_pack then
      break
    end
  end

  -- Py post-processing applies its standard science-pack ratios to new techs.
  table.insert(tier.prerequisites, science_pack)

  data:extend({
    {
      type = "technology",
      name = "pylights-floodlighting-" .. index,
      localised_description = {"technology-description.pylights-floodlighting-" .. index},
      icon = "__pylights__/graphics/icons/floodlight-" .. tier.name .. ".png",
      icon_size = 256,
      prerequisites = tier.prerequisites,
      effects = {{type = "unlock-recipe", recipe = "pylights-" .. tier.name}},
      unit = {
        count = py_science and tier.py_count or tier.base_count,
        time = py_science and tier.py_time or tier.base_time,
        ingredients = ingredients
      },
      order = "a[light]-b[pylights]-" .. index
    }
  })
end
