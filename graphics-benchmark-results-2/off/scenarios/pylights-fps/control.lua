-- Isolated fixed-camera nighttime scene for comparing the startup setting.
-- 128 Huge floodlights and 896 vanilla lamps on the same electric grid.
local function setup()
  local surface = game.create_surface("pylights-fps", {seed = 123456, autoplace_controls = {}})
  surface.generate_with_lab_tiles = true
  surface.request_to_generate_chunks({140, 140}, 10)
  surface.force_generate_chunk_requests()
  surface.daytime = 0.5
  surface.freeze_daytime = true

  local force = game.forces.player
  local supply = assert(surface.create_entity({
    name = "electric-energy-interface", position = {12, 12}, force = force
  }))
  supply.electric_buffer_size = 100000000
  supply.power_production = 100000000
  supply.power_usage = 0
  supply.energy = 100000000

  for row = 0, 15 do
    for column = 0, 15 do
      assert(surface.create_entity({
        name = "substation",
        position = {20 + column * 16, 20 + row * 16},
        force = force
      }))
    end
  end

  local directions = {
    defines.direction.north, defines.direction.east,
    defines.direction.south, defines.direction.west
  }
  for row = 0, 31 do
    for column = 0, 31 do
      local position = {16 + column * 8, 16 + row * 8}
      if (row + column) % 8 == 0 then
        local anchor = assert(surface.create_entity({
          name = "pylights-huge-anchor", position = position, force = force,
          direction = directions[(row % 4) + 1]
        }))
        script.raise_script_built({entity = anchor})
      else
        assert(surface.create_entity({
          name = "small-lamp", position = position, force = force
        }))
      end
    end
  end

  force.set_spawn_position({140, 140}, surface)
end

local function save_scene()
  if game.tick < 60 then return end
  script.on_nth_tick(60, nil)
  local surface = assert(game.surfaces["pylights-fps"])
  local lamps = surface.find_entities_filtered({type = "lamp"})
  assert(#lamps == 1024, "Expected 1024 native lamps")
  for _, lamp in ipairs(lamps) do
    assert(lamp.energy > 0, "Unpowered benchmark lamp")
  end
  log("pyLights FPS scene: 1024 powered lamps")
  game.server_save("pylights-fps")
end

script.on_init(function()
  script.on_nth_tick(1, function()
    script.on_nth_tick(1, nil)
    setup()
  end)
  script.on_nth_tick(60, save_scene)
end)

script.on_event(defines.events.on_player_created, function(event)
  local player = assert(game.get_player(event.player_index))
  local surface = assert(game.surfaces["pylights-fps"])
  assert(player.teleport({140, 140}, surface))
  player.zoom = 1
  log("pyLights FPS scene: camera positioned")
end)
