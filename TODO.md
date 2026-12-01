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

## Rotation architecture replacement

Replace the current single, placeable directional-lamp implementation with a native-rotatable visible building and one internal lamp helper for each placed floodlight.

This is a pre-release implementation change. The mod has not been published, so **do not implement save migration, legacy prototype support, or backward compatibility**. Replace the old implementation directly.

### Prototypes and items

- [ ] Add one visible `simple-entity-with-owner` anchor prototype for each tier, using the existing north/east/south/west off artwork and shadow layers as its four-way picture.
- [ ] Add four internal lamp-helper variants per tier (16 total), each using the matching directional on artwork and native oriented light definition.
- [ ] Keep the existing player-facing item prototypes, item names, icons, recipes, ingredients, technology unlocks, stack sizes, and locale. Point each existing item at its new visible anchor.
- [ ] Do not add a second player-facing item or a hidden placement item.
- [ ] Preserve the existing tier health, mining result, collision footprint, selection footprint, placement grid, beam scale, light size, source offset, power demand, and day/night thresholds.
- [ ] Ensure the visible anchor supports native four-way direction and uses the correct sprite for each direction.
- [ ] Ensure the helper is not player-selectable, mineable, deconstructable, blueprintable, colliding, or a military target.
- [ ] Confirm the helper's illuminated sprite overlays the visible anchor correctly without duplicating the body or shadow; verify render layer and draw order in-game.
- [ ] Confirm the helper is created in the correct position and direction for all four footprints, including the Large and Huge tiers.

### Runtime and entity lifecycle

- [ ] Create exactly one matching lamp helper when an anchor is built by a player, construction robot, space platform, or script.
- [ ] Use Factorio's native entity-rotation event to replace/update the helper when the anchor rotates; do not replace the visible anchor.
- [ ] Handle entity flipping and cloning so the helper always matches the anchor's direction and mirrored state.
- [ ] Ensure blueprint placement and construction-robot placement create exactly one helper automatically.
- [ ] Remove the helper when its anchor is mined, killed, destroyed, or removed by a script, including robot and space-platform mining.
- [ ] Track the anchor/helper relationship in persistent `storage`, using the anchor's unit number and a direct helper reference.
- [ ] Register anchor destruction once and retain that registration through rotations; clear the registration and helper mapping only when the anchor is actually destroyed.
- [ ] Handle save/load and object-destruction events without stale references, orphan helpers, or duplicate helpers.
- [ ] Preserve the anchor's surface, position, direction, force, quality, and mirrored state when creating or replacing its helper.
- [ ] Group helper creation/removal with placement and rotation undo/redo actions where Factorio supports it.
- [ ] Filter build, rotation, and removal events to the relevant anchor prototypes so unrelated entities do not incur mod-specific processing.
- [ ] Remove the old custom Rotate input and directional-lamp replacement handler. Let Factorio rotate the visible anchor natively.
- [ ] Keep runtime work event-driven: no `on_tick` handler, periodic entity scan, or routine `find_entities_filtered` search. Use stored references for normal helper updates and cleanup.

### Automated tests

- [ ] Replace the current single-lamp rotation tests with tests for the anchor/helper architecture.
- [ ] Verify all four anchor prototypes support direction and all four player-facing items place the correct anchor.
- [ ] Test placement in all four cardinal directions for all four tiers.
- [ ] Test native rotation through north, east, south, and west for all four tiers.
- [ ] Verify the helper direction, position, force, quality, and mirrored state match its anchor after placement, rotation, flipping, and cloning.
- [ ] Verify exactly one helper exists per anchor after every supported build/rotation event.
- [ ] Verify mining, robot mining, death, script destruction, and anchor destruction remove the helper.
- [ ] Verify blueprint placement, construction-robot placement, script-raised build/revive, and cloning do not create missing or duplicate helpers.
- [ ] Verify undo and redo of placement and rotation leave the anchor and helper in the correct state.
- [ ] Verify helper entities cannot be selected, mined, deconstructed, blueprinted, or obstruct placement.
- [ ] Verify each helper retains the existing tier's power demand, day/night behaviour, light cone, and directional offset.
- [ ] Verify event filters exclude unrelated entities and no tick handler or periodic world scan is registered.
- [ ] Run the full Factorio 2.1.25 headless CI suite and ensure it passes before merging.

The existing checks below validate the current single-entity implementation only. They do not validate the replacement architecture; the new tests above must pass before the replacement is considered complete.

## Existing implementation automated validation (baseline)

- [x] Run the mod under Factorio 2.1.25 headless.
- [x] Inspect all 16 production directional lamp prototypes.
- [x] Verify each tier's directional cone scale and fixed light size.
- [x] Verify cardinal orientation and footprint-based light-source offsets.
- [x] Create all 16 production lamp entities in the headless scenario.
- [x] Exercise the current Rotate handler through all four directions.
- [x] Verify held-item and cursor-ghost guards.
- [x] Verify ordinary entities are unaffected.
- [x] Verify no tick polling is registered.
- [x] Verify all icon and directional artwork files exist and have the expected PNG format and dimensions.
- [x] Verify all 16 lamp prototypes reference the matching off, on, and shadow sprites.
- [x] Verify the shadow image is configured as a shadow layer and each tier uses its intended sprite scale.

## Performance

- [ ] Benchmark the current one-entity implementation as a baseline using a fixed test map and consistent Factorio settings.
- [ ] Benchmark the anchor/helper implementation with 100, 500, and 1,000 placed floodlights under equivalent conditions.
- [ ] Compare simulation UPS, entity update time, script update time, render preparation/render time, and memory or save-size impact where measurable.
- [ ] Compare both steady-state operation and relevant lighting conditions, keeping the number of active floodlights and electrical network conditions equivalent.
- [ ] Record the results and decide whether the additional entity and sprite-layer overhead is acceptable before merging.
- [ ] Check that event filtering and direct helper references avoid unnecessary Lua work; confirm there are no periodic scans or per-tick updates.

## In-game validation

- [ ] Confirm the mod loads with the current Pyanodon mod set.
- [ ] Confirm all four recipes unlock at the intended technology.
- [ ] Confirm the placement preview rotates through all four directions when R is pressed while holding the floodlight item.
- [ ] Confirm pressing R over a placed floodlight rotates the visible anchor natively and the helper follows immediately.
- [ ] Confirm all four tiers display the correct north, east, south, and west artwork.
- [ ] Confirm the beam faces north, east, south, and west as expected for every tier.
- [ ] Check sprite scale, base-to-hitbox alignment, overhang, clipping, shadow placement, and on/off overlay at normal gameplay zoom.
- [ ] Confirm the lamp switches off during daylight.
- [ ] Confirm daylight shutdown stops electricity consumption.
- [ ] Confirm power loss extinguishes the floodlight.
- [ ] Measure actual light reach and cone width for Small, Medium, Large, and Huge.
- [ ] Test two Huge floodlights at opposite edges of the 128-tile ribbon.
- [ ] Confirm the 1x1, 2x2, 3x3, and 4x4 placement footprints.
- [ ] Confirm blueprints, rotated blueprints, and construction robots place the anchor and create exactly one matching helper.
- [ ] Confirm mining and destroying a floodlight removes its helper without leaving an invisible or unselectable entity behind.
- [ ] Confirm the helper and anchor remain correctly aligned after save/load.

## Follow-up

- [ ] Tune light intensity and power consumption from in-game results.
- [ ] Review Pyanodon recipe balance after testing.
- [ ] Remove all proof-of-concept-only prototypes, scripts, and tests before release.
- [ ] Update README.md, changelog.txt, and automated-test documentation to describe the final anchor/helper implementation and its measured performance.
