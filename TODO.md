# TODO

The current lamp-head layouts are Small 1x1, Medium 2x1, Large 3x1, and Huge 4x1. Placement footprints remain 1x1, 2x2, 3x3, and 4x4.

## Graphics

- [x] Create one editable Blender source model for each tier.
- [x] Render north, east, south, and west views for every tier.
- [x] Render separate off, on, and shadow images for every direction.
- [x] Replace the old tier icons with artwork matching the current one-, two-, three-, and four-head designs.
- [x] Organise the four source models and 48 rendered PNGs in the repository.
- [x] Connect the custom directional off, on, and shadow artwork to all 16 lamp prototypes.
- [x] Review the four directional renders for each tier and confirm they are distinct cardinal views.
- [ ] Confirm each sprite's lamp-face direction matches its native light direction in-game.
- [ ] Check sprite scale, shift, overhang, clipping, and shadow placement at normal gameplay zoom.
- [ ] Confirm the off and on artwork changes correctly in-game.

## Automated validation

- [x] Run the mod under Factorio 2.1.25 headless.
- [x] Inspect all 16 production directional lamp prototypes.
- [x] Verify each tier's directional cone scale and fixed light size.
- [x] Verify cardinal orientation and footprint-based light-source offsets.
- [x] Create all 16 production lamp entities in the headless scenario.
- [x] Exercise the actual Rotate handler through all four directions.
- [x] Verify held-item and cursor-ghost guards.
- [x] Verify ordinary entities are unaffected.
- [x] Verify no tick polling is registered.
- [x] Verify all icon and directional artwork files exist and have the expected PNG format and dimensions.
- [x] Verify all 16 lamp prototypes reference the matching off, on, and shadow sprites.
- [x] Verify the shadow image is configured as a shadow layer and each tier uses its intended sprite scale.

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

## Follow-up

- [ ] Tune light intensity and power consumption from in-game results.
- [ ] Review Pyanodon recipe balance after testing.
