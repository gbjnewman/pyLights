# TODO

## Automated validation

- [x] Run the mod under Factorio 2.1.25 headless.
- [x] Inspect all 16 production directional lamp prototypes.
- [x] Verify each tier's directional cone scale and fixed light size.
- [x] Verify cardinal orientation and footprint-based source offsets.
- [x] Create all 16 production lamp entities in the headless scenario.
- [x] Exercise the actual Rotate handler through all four directions.
- [x] Verify held-item and cursor-ghost guards.
- [x] Verify ordinary entities are unaffected.
- [x] Verify no tick polling is registered.
- [x] Remove temporary diagnostic prototypes and their validation code.

## In-game validation

- [ ] Confirm the mod loads with the current Pyanodon mod set.
- [ ] Confirm all four recipes unlock at the intended technology.
- [ ] Confirm the normal Rotate control invokes the handler in a graphical game.
- [ ] Confirm the beam faces north, east, south, and west as expected.
- [ ] Confirm the lamp switches off during daylight.
- [ ] Confirm daylight shutdown stops electricity consumption.
- [ ] Confirm power loss extinguishes the floodlight.
- [ ] Measure actual light reach and cone width for Small, Medium, Large, and Huge.
- [ ] Test two Huge floodlights at opposite edges of the 128-tile ribbon.
- [ ] Confirm the 1x1, 2x2, 3x3, and 4x4 placement footprints.
- [ ] Confirm rotated variants can be revived and built from blueprints using the tier item.

## Graphics

- [x] Add tier-specific 128x128 icons for inventory items, recipes, and directional lamp prototypes.
- [ ] Replace the vanilla lamp body and light overlays with purpose-built in-world floodlight sprites, including consistent cardinal directions.

## Follow-up

- [ ] Replace the placeholder vanilla lamp artwork with purpose-built floodlight graphics.
- [ ] Tune light intensity and power consumption from in-game results.
- [ ] Review Pyanodon recipe balance after testing.
