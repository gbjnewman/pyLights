-- Compare the pre-native anchor/helper implementation with the native-lamp
-- implementation. The benchmark creates final placed entities directly so
-- steady-state simulation cost is measured, not one-time placement latency.
local mode = "legacy"
local tier = "small"
local count = 100

local function run_benchmark()
  assert(mode == "legacy" or mode == "native", "Unknown benchmark mode: " .. mode)
  assert(tier == "small" or tier == "medium" or tier == "large" or tier == "huge",
    "Unknown floodlight tier: " .. tier)

  local surface = game.create_surface("pylights-benchmark", {
    seed = 123456,
    autoplace_controls = {},
    width = 0,
    height = 0
  })

  surface.generate_with_lab_tiles = true
  surface.request_to_generate_chunks({0, 0}, 10)
  surface.force_generate_chunk_requests()

  local force = game.forces.player
  surface.daytime = 0.5
  surface.ticks_per_day = 1200

  -- The largest case is 1,000 Huge lamps (110 MW total). Keep every case
  -- fully powered so brownouts do not contaminate the comparison.
  local supply = assert(surface.create_entity({
    name = "electric-energy-interface",
    position = {12, 12},
    force = force
  }))
  supply.electric_buffer_size = 1000000000
  supply.power_production = 1000000000
  supply.power_usage = 0
  supply.energy = 1000000000

  for row = 0, math.floor((count - 1) / 64) do
    for column = 0, 15 do
      assert(surface.create_entity({
        name = "substation",
        position = {20 + column * 16, 20 + row * 16},
        force = force
      }))
    end
  end

  local helper_name = "pylights-" .. tier .. "-lamp-north"
  local native_name = "pylights-" .. tier .. "-native-north"

  for index = 1, count do
    local position = {
      x = 16 + ((index - 1) % 32) * 8,
      y = 16 + math.floor((index - 1) / 32) * 8
    }

    if mode == "legacy" then
      local anchor = assert(surface.create_entity({
        name = "pylights-" .. tier .. "-anchor-electric",
        direction = defines.direction.north,
        position = position,
        force = force
      }), "Could not create legacy " .. tier .. " anchor " .. index)

      -- This is the same event path used by the legacy build handlers. It
      -- creates the hidden lamp helper and registers its anchor in storage.
      script.raise_script_built({entity = anchor})
    else
      assert(surface.create_entity({
        name = native_name,
        position = position,
        force = force
      }), "Could not create native " .. tier .. " lamp " .. index)
    end
  end

  local save_name = "pylights-benchmark-" .. mode .. "-" .. tier .. "-" .. count
  log("pyLights benchmark: created " .. mode .. " " .. tier
    .. " with " .. count .. " floodlights")

  script.on_nth_tick(60, function()
    if game.tick < 60 then
      return
    end

    local lamp_name = mode == "legacy" and helper_name or native_name
    local lamps = surface.find_entities_filtered({name = lamp_name})
    assert(#lamps == count,
      "Expected " .. count .. " " .. lamp_name .. " entities, found " .. #lamps)

    for _, lamp in ipairs(lamps) do
      assert(lamp.is_connected_to_electric_network(),
        "Benchmark lamp is not connected to an electric network")
      assert(lamp.energy > 0, "Benchmark lamp has no stored energy")
    end

    log("pyLights benchmark: saving " .. save_name
      .. " with " .. #lamps .. " powered lamps")
    script.on_nth_tick(60, nil)
    game.server_save(save_name)
  end)
end

script.on_init(function()
  script.on_nth_tick(1, function()
    if game.tick == 0 then
      return
    end
    script.on_nth_tick(1, nil)
    run_benchmark()
  end)
end)
