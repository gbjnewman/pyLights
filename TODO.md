# TODO

## Automated validation

- [x] Run the mod under Factorio 2.1.25 headless.
- [x] Inspect all 16 generated directional lamp prototypes.
- [x] Verify cardinal orientation and source offsets.
- [x] Exercise the actual Rotate handler through all four directions.
- [x] Verify held-item and cursor-ghost guards.
- [x] Verify ordinary entities are unaffected.
- [x] Verify no tick polling is registered.
- [x] Confirm all ten diagnostic light prototypes load with their intended settings.

## Directional-light investigation

- [x] Confirm the vanilla character cone renders visibly when used by a lamp.
- [x] Confirm the baseline cone points north.
- [x] Test light size 75 with picture scale fixed at 2; result was diffuse ambient illumination, not a useful extended cone.
- [x] Test picture scale 4 with light size fixed at 2; the cone remains directional and is visibly larger and wider.
- [x] Test picture scale 6 with light size fixed at 2; a clean test shows a broad, long directional beam.
- [x] Test picture scale 8 with light size fixed at 2; the cone remains directional and illuminates a substantially broader area.
- [x] Test picture scale 10 with light size fixed at 2; the cone remains directional and is extremely broad.
- [ ] Compare the remaining light sizes 8, 16, and 32 with picture scale fixed at 2 if needed after the sprite-scale experiment.
- [ ] Measure the useful beam length and width in the graphical game.
- [ ] Compare the vanilla character light source offset against a zero offset, keeping size 2 and picture scale 10 fixed.
- [ ] Establish the production source offset so the beam begins at the floodlight rather than being displaced.
- [ ] Select cone picture scales and light radii suitable for each tier after source placement and ribbon-world coverage are measured.
- [ ] Update production prototypes so the cone picture scale is independently configurable per tier; do not reuse the lamp-body picture scale.
- [ ] Remove the diagnostic prototypes and test-only runtime code before release.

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
