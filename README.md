# pyLights

Directional electric floodlights for Factorio 2.1, with four sizes intended for large factory layouts and ribbon worlds.

## Tiers

| Tier | Placement footprint | Lamp-head layout | Directional cone scale | Light size | Power while on |
| --- | ---: | ---: | ---: | ---: | ---: |
| Small | 1x1 | 1x1 | 2.5 | 2 | 5 kW |
| Medium | 2x2 | 2x1 | 5 | 2 | 20 kW |
| Large | 3x3 | 3x1 | 7.5 | 2 | 45 kW |
| Huge | 4x4 | 4x1 | 10 | 2 | 110 kW |

The lamp-head layout describes the number of heads in one horizontal row. It is separate from the placement footprint, which remains 1x1, 2x2, 3x3, and 4x4.

## Graphics

Each tier has a 256x256 transparent PNG icon under `graphics/icons/`. The icons use the corresponding east-facing, unlit (`east-off`) world sprite for the one-, two-, three-, or four-head design. They are used by the inventory item, recipe, and directional lamp prototypes.

The editable Blender source models are:

- `blender/floodlight-small.blend`
- `blender/floodlight-medium.blend`
- `blender/floodlight-large.blend`
- `blender/floodlight-huge.blend`

Rendered in-world artwork is stored under `graphics/entity/floodlight/<tier>/`. Each tier has north, east, south, and west renders, with separate `off`, `on`, and `shadow` PNGs. All 48 rendered files are 256x256 RGBA images.

The in-world renders are connected to all 16 directional lamp prototypes. Each direction uses its matching unlit body render and shadow as the base picture, with the matching lit render overlaid when the lamp is powered. The directional beam itself remains Factorio's native oriented light.

The source images are 256x256 RGBA PNGs. Sprite scales are 0.5 for Small, 0.75 for Medium, 1.0 for Large, and 1.25 for Huge. The source renders share matching off/on silhouettes, allowing the lit render to overlay the unlit base without changing the sprite alignment.

## Direction and lighting

Each tier has four internal lamp variants with fixed north, east, south, and west light orientations.

Place a floodlight, hover over it, and press the normal **Rotate** control (R by default) to rotate its beam clockwise. The mod links to the game's Rotate control, so it follows any key remapping. If an item or blueprint is held in the cursor, the normal rotate action is left alone. Rotating swaps the underlying lamp variant; it does not create a separate rendering object.

The cone scales are proportional to each tier's footprint. They scale the vanilla directional `light-cone.png` sprite; they are not tile distances. The `LightDefinition.size` remains 2. Increasing that value does not produce the same directional beam as scaling the cone sprite.

The light source is shifted to the leading edge of the building footprint in the direction the beam faces.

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

- All 16 production lamp prototypes load with the expected cardinal orientation, tier-specific sprite scale, cone scale, light size, and source offset.
- All 16 prototypes reference their matching directional off, on, and shadow sprites, with the shadow rendered as a shadow layer.
- All 16 production lamp entities can be created in-game.
- The linked Rotate handler cycles through all four directions.
- A held item or cursor ghost prevents rotation.
- Ordinary entities are unaffected.
- The rotation system does not register tick polling.
- All four icon files and all 48 directional artwork files exist and have the expected PNG dimensions and RGBA format.

Headless Factorio validates prototype loading and runtime Lua behaviour. It does not render the light or sprites, so graphical testing is still required to establish sprite alignment, beam direction, useful beam reach, width, and ribbon-world coverage.

## Performance

Each placed production floodlight is one native lamp entity with one native oriented light. There is no persistent rendering object, no `on_tick` handler, and no background scan. The only Lua work occurs when a player presses the rotate control while hovering over one of the floodlights.
