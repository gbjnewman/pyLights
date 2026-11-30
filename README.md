# pyLights

Directional electric floodlights for Factorio 2.1, with four sizes intended for large factory layouts and ribbon worlds.

## Tiers

| Tier | Footprint | Configured light radius | Power while on |
| --- | ---: | ---: | ---: |
| Small | 1x1 | 16 tiles | 5 kW |
| Medium | 2x2 | 32 tiles | 20 kW |
| Large | 3x3 | 48 tiles | 45 kW |
| Huge | 4x4 | 75 tiles | 110 kW |

The configured values are passed to Factorio's `LightDefinition.size`, which controls the light radius in tiles. This is not a measurement of forward beam length or useful coverage. The oriented light's picture, source displacement, and the engine's light falloff also affect the rendered result.

The previous x5 size conversion has been removed. The current 16/32/48/75 values are provisional configuration values, not verified beam distances.

The production lights use Factorio's vanilla `light-cone.png` asset. Using the same asset as vanilla characters and vehicles does not, by itself, establish that our lamp prototypes render the desired cone or reach.

## Direction

Lamp prototypes cannot be rotated directly with the normal rotate control. Each tier therefore has four internal lamp variants with fixed north, east, south, and west light orientations.

Place a floodlight, hover over it, and press the normal **Rotate** control (R by default) to rotate its beam clockwise. The mod links to the game's Rotate control, so it follows any key remapping. If an item or blueprint is held in the cursor, the normal rotate action is left alone. Rotating swaps the underlying lamp variant; it does not create a separate rendering object.

## Day/night and power

Floodlights use Factorio's native `lamp` prototype:

- The engine switches them on and off using the native darkness thresholds.
- Electricity is drawn only while the lamp is on.
- Power demand is handled by the electric network.
- No Lua polling or per-tick entity scans are used.

The control script only handles the linked rotate-key event. It does not run every tick.

## Technology and recipes

When the Pyanodon electric-energy-distribution technologies are present, the tiers unlock at Electric Energy Distribution 1 through 4.

In a base-game installation, tiers without a matching distribution technology fall back to the latest available distribution technology. Large and Huge use Pyanodon materials when those items are present; otherwise they use base-game ingredients.

## Automated validation

GitHub Actions runs Factorio 2.1.25 headless and checks:

- All 16 production lamp prototypes are generated with the expected cardinal orientation, configured radius, and source offset.
- All ten diagnostic light prototypes load with their intended size, sprite scale, and source offset.
- The linked Rotate handler cycles through all four directions.
- A held item or cursor ghost prevents rotation.
- Ordinary entities are unaffected.
- The rotation system does not register tick polling.

These tests validate prototype loading and runtime Lua behaviour. Headless Factorio does not render the light, so it cannot establish the visible cone shape, useful range, or beam width.

## Directional-light investigation

The investigation branch temporarily includes ten hidden diagnostic lamps. All use the vanilla character's oriented flashlight light, without its separate ambient light. They use an independent power source and render regardless of daylight.

The first screenshot test confirmed that `pylights-test-cone` produces a clearly visible north-facing cone when used by a lamp.

The diagnostic variants isolate two properties:

| Diagnostic entity | Light size | Picture scale | Variable being tested |
| --- | ---: | ---: | --- |
| `pylights-test-cone` | 2 | 2 | Vanilla baseline |
| `pylights-test-size-8` | 8 | 2 | Light radius |
| `pylights-test-size-16` | 16 | 2 | Light radius |
| `pylights-test-size-32` | 32 | 2 | Light radius |
| `pylights-test-size-75` | 75 | 2 | Light radius |
| `pylights-test-scale-4` | 2 | 4 | Sprite dimensions |
| `pylights-test-scale-6` | 2 | 6 | Sprite dimensions |
| `pylights-test-scale-8` | 2 | 8 | Sprite dimensions |
| `pylights-test-scale-10` | 2 | 10 | Sprite dimensions |
| `pylights-test-shift-zero` | 2 | 10 | Source offset (zero) |

Every variant keeps the vanilla light's shift, orientation, intensity, and colour. Only the listed light size or picture scale changes.

### Graphical observations

- The vanilla baseline (`size = 2`, `picture.scale = 2`) renders as a visible directional cone.
- The `size = 75` variant (`picture.scale = 2`) was observed in-game as broad, diffuse ambient illumination rather than a useful extended cone.

The scale-4, scale-6, scale-8, and scale-10 variants have all been visually confirmed to retain a directional cone with `size = 2`. Scale 10 produces an extremely broad beam while retaining a defined forward cone. The screenshots use different camera framing, so exact beam dimensions cannot yet be compared quantitatively.

The Factorio API defines `LightDefinition.size` as the light radius in tiles. The oriented-light `picture` is a required sprite. The current production prototype fixes the cone sprite scale at 2 for every tier; the tier field named `picture_scale` changes the lamp body's on/off graphics, not the cone. Therefore, the scale experiments have not yet changed production floodlights. The next experiment isolates source position by comparing the vanilla character light's inherited `shift` with a zero shift, keeping `size = 2` and cone picture scale 10 unchanged.

To test a variant in a running game, open the console and run the command below. Change the final entity name to select another variant. The command removes all diagnostic lamps on the current surface before creating one replacement:

```lua
/c local p=game.player; local s=p.surface; for _,e in pairs(s.find_entities_filtered{name={"pylights-test-cone","pylights-test-size-8","pylights-test-size-16","pylights-test-size-32","pylights-test-size-75","pylights-test-scale-4","pylights-test-scale-6","pylights-test-scale-8","pylights-test-scale-10","pylights-test-shift-zero"}}) do e.destroy() end; s.create_entity{name="pylights-test-shift-zero",position={p.position.x,p.position.y-3},force=p.force}
```

These prototypes are temporary investigation tooling and must be removed before a release.

## Current status

The vanilla oriented cone has been visually confirmed in Factorio 2.1.25. Increasing light size to 75 produces diffuse illumination rather than the required focused beam. Picture scales 4, 6, 8, and 10 all preserve a directional cone at `size = 2`; scale 10 gives an extremely broad beam. The screenshots use different camera framing, so exact beam dimensions and ribbon-world coverage have not yet been measured. The player's own flashlight is a separate visible light source. Production still uses cone picture scale 2 for all tiers: the existing tier `picture_scale` field scales the lamp body graphics, not the oriented cone. No production light geometry, tier balance, or power settings have been changed. The next test isolates the light source offset.

## Performance

Each placed production floodlight is one native lamp entity with one native oriented light. There is no persistent rendering object, no `on_tick` handler, and no background scan. The only Lua work occurs when a player presses the rotate control while hovering over one of the floodlights.
