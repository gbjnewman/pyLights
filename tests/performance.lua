local performance = {}

function performance.run(mode, count)
  assert(mode == "baseline" or mode == "new",
    "Unknown performance benchmark mode: " .. tostring(mode))
  assert(count == 100 or count == 500 or count == 1000,
    "Unsupported performance benchmark entity count: " .. tostring(count))

  local surface = game.create_surface("pylights-benchmark", {
    autoplace_controls = {},
    width = 0,
    height = 0
  })

  surface.generate_with_lab_tiles = true
  surface.request_to_generate_chunks({0, 0}, 10)
  surface.force_generate_chunk_requests()

  local force = game.forces.player

  for index = 1, count do
    local position = {
      x = 16 + ((index - 1) % 32) * 8,
      y = 16 + math.floor((index - 1) / 32) * 8
    }

    if mode == "baseline" then
      assert(surface.create_entity({
        name = "pylights-small-lamp-north",
        position = position,
        force = force
      }), "Could not create baseline lamp " .. index)
    else
      local anchor = assert(surface.create_entity({
        name = "pylights-small-anchor",
        position = position,
        force = force
      }), "Could not create benchmark anchor " .. index)

      script.raise_script_built({entity = anchor})
    end
  end

  local save_name = "pylights-benchmark-" .. mode .. "-" .. count
  log("pyLights benchmark: saving " .. mode .. " with " .. count .. " floodlights")
  game.auto_save(save_name)

  -- Allow the autosave to complete before the test process exits.
  script.on_nth_tick(120, function()
    script.finish_test(true)
  end)
end

return performance
