-- The Huge floodlight's nominal beam extends about 122 tiles from the
-- lamp. Factorio's vanilla 20-tile light search distance can cull it
-- while its illumination is still inside the camera view.
local constants = data.raw["utility-constants"]["default"]
constants.light_renderer_search_distance_limit =
  math.max(constants.light_renderer_search_distance_limit, 128)
