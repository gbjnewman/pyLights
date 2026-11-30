# pyLights

Directional electric floodlights for Factorio 2.1, with four sizes intended for large factory layouts and ribbon worlds.

## Tiers

| Tier | Footprint | Directional cone scale | Light size | Power while on |
| --- | ---: | ---: | ---: | ---: |
| Small | 1x1 | 2.5 | 2 | 5 kW |
| Medium | 2x2 | 5 | 2 | 20 kW |
| Large | 3x3 | 7.5 | 2 | 45 kW |
| Huge | 4x4 | 10 | 2 | 110 kW |

## Icons and entity graphics

Each tier has a distinct 64x64 transparent PNG icon under `graphics/icons/`. The icons are assigned to the inventory item, recipe, and all four internal directional lamp variants. The artwork makes the tier progression visible in the inventory and crafting interfaces: one lamp, two lamps, three lamps, and a nine-panel array.

These are UI icons. The Huge north-facing prototype now has its first purpose-built in-world sprite set: a 256x256 body, illuminated lamp-face overlay, and separate shadow rendered at 0.5 scale. The other 15 directional variants still use the vanilla small-lamp artwork pending their matching sprites. The directional beam remains Factorio's native oriented light. The four icons remain the canonical design references for the in-world artwork: preserve their exact one-, two-, three-, and nine-head tier designs, shared industrial construction, palette, and isometric pixel-art treatment. The production workflow and acceptance criteria are tracked in [TODO.md](TODO.md) under Graphics.

The cone scales are proportional to each tier's footprint. They scale the vanilla directional `light-cone.png` sprite; they are not tile distances. The `LightDefinition.size` remains 2 for every tier. In the graphical investigation, increasing that value to 75 with the vanilla cone scale produced diffuse illumination, while increasing the cone sprite scale retained the directional beam.

Scales 4, 6, 8, and 10 were visually confirmed to retain a directional cone at light size 2. The smaller tier values (2.5 and 5) and the interpolated large value (7.5) follow the same proportional progression. Exact useful beam lengths and widths still require measurement in the target save; sprite scale is not a guaranteed tile-coverage measurement.

The light source is shifted to the leading edge of the building footprint in the direction the beam faces. The existing 1x1, 2x2, 3x3, and 4x4 collision and selection footprints are unchanged.

## Direction

Each tier has four internal lamp variants with fixed north, east, south, and west light orientations.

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

- All 16 production lamp prototypes load with the expected cardinal orientation, tier-specific cone scale, light size, and source offset.
- All 16 production lamp entities can be created in-game.
- The linked Rotate handler cycles through all four directions.
- A held item or cursor ghost prevents rotation.
- Ordinary entities are unaffected.
- The rotation system does not register tick polling.

Headless Factorio validates prototype loading and runtime Lua behaviour. It does not render the light, so graphical testing is still required to establish useful beam reach, width, and full ribbon-world coverage.

## Performance

Each placed production floodlight is one native lamp entity with one native oriented light. There is no persistent rendering object, no `on_tick` handler, and no background scan. The only Lua work occurs when a player presses the rotate control while hovering over one of the floodlights.
