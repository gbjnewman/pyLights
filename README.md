# pyLights

Directional electric floodlights for Factorio 2.1, with four sizes intended for large factory layouts and ribbon worlds.

## Tiers

| Tier | Footprint | Target radius | Power while on |
| --- | ---: | ---: | ---: |
| Small | 1x1 | 16 tiles | 5 kW |
| Medium | 2x2 | 32 tiles | 20 kW |
| Large | 3x3 | 48 tiles | 45 kW |
| Huge | 4x4 | 75 tiles | 110 kW |

The target radii are expressed directly in Factorio tiles. Factorio 2.1 documents `LightDefinition.size` as the light radius in tiles. The earlier prototype incorrectly multiplied these values by five; this caused excessively large, diffuse illumination. The current implementation uses the documented values directly.

The oriented light source is shifted to the front edge of each building footprint so the beam starts at the floodlight rather than at the centre of its footprint. The light uses the vanilla `light-cone.png` sprite, the same directional-light asset used by vanilla vehicles and the character flashlight.

Two Huge floodlights placed at opposite edges of a 128-tile ribbon world have a nominal combined reach of 150 tiles, giving 22 tiles of nominal overlap. The overlap is intentional to compensate for light falloff. Actual useful coverage still needs in-game measurement.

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

## Current status

The four tiers, native lamp prototypes, and event-driven direction switching are implemented. The corrected light geometry has not yet been validated in the Factorio runtime.

## Performance

Each placed floodlight is one native lamp entity with one native oriented light. There is no persistent rendering object, no `on_tick` handler, and no background scan. The only Lua work occurs when a player presses the rotate control while hovering over one of the floodlights.

## Outstanding validation

- Confirm the mod loads on Factorio 2.1, both with and without Pyanodons.
- Confirm the normal Rotate control cycles the beam clockwise.
- Confirm that the beam faces the intended cardinal direction.
- Measure actual light reach and cone width for every tier, especially Huge.
- Confirm native daytime shutdown and zero daytime power draw.
- Confirm the 1x1, 2x2, 3x3, and 4x4 placement footprints.
- Test two Huge floodlights at opposite edges of a 128-tile ribbon world.
