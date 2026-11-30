# TODO

## Automated validation

- [x] Run the mod under Factorio 2.1.25 headless.
- [x] Inspect all 16 generated directional lamp prototypes.
- [x] Verify cardinal orientation and source offsets.
- [x] Exercise the actual Rotate handler through all four directions.
- [x] Verify held-item and cursor-ghost guards.
- [x] Verify ordinary entities are unaffected.
- [x] Verify no tick polling is registered.

## Directional-light investigation

- [ ] Pull the investigation branch and spawn the hidden `pylights-test-cone` prototype using the README command.
- [ ] Confirm that the vanilla character cone renders visibly when used by a lamp.
- [ ] Confirm that the cone points north.
- [ ] Compare the baseline cone against the current production floodlights.
- [ ] Measure useful beam length and width in the graphical game.
- [ ] Establish how to extend the beam to the intended tier coverage without producing diffuse illumination.
- [ ] Remove the diagnostic prototype and test-only runtime code before release.

## Remaining in-game validation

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

## Follow-up

- [ ] Replace the placeholder vanilla lamp artwork with purpose-built floodlight graphics.
- [ ] Tune light intensity and power consumption from in-game results.
- [ ] Review Pyanodon recipe balance after testing.
