local mode = "baseline"
local count = 100

local function run_benchmark()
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

  -- Both implementations use the same electrical supply and pole layout.
  local supply = assert(surface.create_entity({
    name = "electric-energy-interface",
    position = {12, 12},
    force = force
  }))
  supply.electric_buffer_size = 10000000
  supply.power_production = 10000000
  supply.power_usage = 0
  supply.energy = 10000000

  for row = 0, math.floor((count - 1) / 64) do
    for column = 0, 15 do
      assert(surface.create_entity({
        name = "substation",
        position = {20 + column * 16, 20 + row * 16},
        force = force
      }))
    end
  end

  for index = 1, count do
    local position = {
      x = 16 + ((index - 1) % 32) * 8,
      y = 16 + math.floor((index - 1) / 32) * 8
    }

    if mode == "baseline" then
      assert(surface.create_entity({
        name = "pylights-small-north",
        position = position,
        force = force
      }), "Could not create baseline lamp " .. index)
    else
      local anchor = assert(surface.create_entity({
        name = "pylights-small-anchor",
        direction = defines.direction.north,
        position = position,
        force = force
      }), "Could not create benchmark anchor " .. index)

      script.raise_script_built({entity = anchor})
    end
  end

  local save_name = "pylights-benchmark-" .. mode .. "-" .. count
  log("pyLights benchmark: created " .. mode .. " with " .. count .. " floodlights")

  script.on_nth_tick(60, function()
    if game.tick < 60 then
      return
    end

    local lamp_name = mode == "baseline" and "pylights-small-north"
      or "pylights-small-lamp-north"
    local lamps = surface.find_entities_filtered({name = lamp_name})
    assert(#lamps == count, "Expected " .. count .. " " .. lamp_name .. " entities, found " .. #lamps)
    for _, lamp in ipairs(lamps) do
      assert(lamp.energy > 0, "Benchmark lamp has no power")
    end
    log("pyLights benchmark: saving " .. save_name .. " with " .. #lamps .. " powered lamps")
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
