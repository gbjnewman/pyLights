# TODO

The current lamp-head layouts are Small 1x1, Medium 2x1, Large 3x1, and Huge 4x1. Placement footprints remain 1x1, 2x2, 3x3, and 4x4.

## Graphics

- [x] Create one editable Blender source model for each tier.
- [x] Render north, east, south, and west views for every tier.
- [x] Render separate off, on, and shadow images for every direction.
- [x] Replace the old tier icons with artwork matching the current one-, two-, three-, and four-head designs.
- [x] Organise the four source models and 48 rendered PNGs in the repository.
- [x] Connect directional off/shadow artwork to four anchor prototypes and on artwork to 16 lamp helpers.
- [x] Review the four directional renders for each tier and confirm they are distinct cardinal views.
- [x] Confirm each sprite's lamp-face direction matches its native light direction in-game; cardinal facing is correct.
- [x] Displace the cone centre forward with tier- and direction-specific lamp-head offsets.
- [x] Reduce the forward displacement by 0.5 tiles per unit of cone scale to close the dark gap observed in the east-facing screenshots.
- [x] Verify cone-tip alignment for Small in every direction and Medium, Large and Huge facing east, south or west.
- [x] Apply north-only horizontal corrections for Medium, Large and Huge based on the in-game screenshots.
- [x] Verify the three corrected north-facing beams in-game.
- [ ] Check sprite scale, shift, overhang, clipping, and shadow placement at normal gameplay zoom.
- [ ] Confirm the off and on artwork changes correctly in-game.

## Rotation architecture replacement

Replace the current single, placeable directional-lamp implementation with a native-rotatable visible building and one internal lamp helper for each placed floodlight.

This is a pre-release implementation change. The mod has not been published, so **do not implement save migration, legacy prototype support, or backward compatibility**. Replace the old implementation directly.

### Prototypes and items

- [x] Add one visible `simple-entity-with-owner` anchor prototype for each tier, using the existing north/east/south/west off artwork and shadow layers as its four-way picture.
- [x] Add four internal lamp-helper variants per tier (16 total), each using the matching directional on artwork and native oriented light definition.
- [x] Keep the existing player-facing item prototypes, item names, icons, recipes, ingredients, technology unlocks, stack sizes, and locale. Point each existing item at its new visible anchor.
- [x] Do not add a second player-facing item or a hidden placement item.
- [x] Preserve the existing tier health, mining result, collision footprint, selection footprint, placement grid, beam scale, light size, power demand, and day/night thresholds; position the cone centre forward of the lamp head using the sprite-scaled head offset.
- [x] Ensure native four-way direction and check the corresponding sprite references (visual check below).
- [x] Ensure the helper is not player-selectable, mineable, deconstructable, blueprintable, colliding, or a military target.
- [ ] Confirm the helper's illuminated sprite overlays the visible anchor correctly without duplicating the body or shadow; verify render layer and draw order in-game.
- [x] Add a left-click settings GUI for the visible anchor with an Always on checkbox controlling the hidden lamp.
- [x] Use Factorio's built-in `open-gui` control for settings interaction, respecting the normal anchor selection box and the player's key binding.
- [x] Ensure visible sprite overhang outside the selection box is not clickable.
- [x] Ignore settings-input clicks made over GUIs.
- [x] Preserve the Always on setting when the helper is replaced during rotation.
- [x] Verify the settings GUI opens only within the intended click area in-game.
- [x] Verify the Always on checkbox changes actual lamp behaviour.
- [x] Confirm the helper is created in the correct position and direction for all four footprints, including the Large and Huge tiers.

### Runtime and entity lifecycle

- [x] Create helpers for player, script, and construction-robot builds; actual construction-robot blueprint placement and deconstruction verified in-game.
- [x] Use Factorio's native entity-rotation event to replace/update the helper when the anchor rotates; do not replace the visible anchor.
- [x] Verify whole-area cloning does not duplicate helpers and preserves Always on for all four tiers (engine-driven headless test passed).
- [x] Verify that damage to a hidden lamp cannot leave an otherwise intact anchor unlit (lethal explosion damage test passed for all four tiers).
- [x] Verify actual blueprint construction by robots (including rotated blueprints; verified in-game).
- [x] Verify actual player mining and construction-robot deconstruction; verified in-game.
- [x] Verify actual entity death (engine-driven headless test passed).
- [x] Track the anchor/helper relationship in persistent `storage`, using the anchor's unit number and a direct helper reference.
- [x] Register anchor destruction once and retain that registration through rotations; clear the registration and helper mapping only when the anchor is actually destroyed.
- [x] Verify save/reload with all four tiers; anchors and helpers remained aligned and functional after loading, rotation, mining, and robot deconstruction.
- [x] Verify independently raised object-destruction events without stale references, orphan helpers, or duplicate helpers (actual deferred engine callbacks tested).
- [x] Preserve the anchor's surface, position, direction, force, quality, and mirrored state when creating or replacing its helper.
- [x] Group helper creation/removal with placement and rotation undo actions; verify actual undo and redo below.
- [x] Filter build, clone, teleport and removal events to anchor names; rotation/flip use a constant-time name lookup, while settings use the built-in Open GUI control and the selected entity.
- [x] Remove the old custom Rotate input and directional-lamp replacement handler. Let Factorio rotate the visible anchor natively.
- [x] Keep runtime work event-driven: no `on_tick` handler, periodic entity scan, or runtime `find_entities_filtered` call. Use stored references for normal helper updates and cleanup.

### Automated tests

- [x] Replace the current single-lamp rotation tests with tests for the anchor/helper architecture.
- [x] Verify all four anchor prototypes support direction and all four player-facing items place the correct anchor.
- [x] Test placement in all four cardinal directions for all four tiers.
- [x] Test native rotation through north, east, south, and west for all four tiers.
- [x] Verify the helper direction, surface, position, force, quality, and mirrored state match its anchor after placement, rotation, flipping, direct cloning and same-surface teleportation.
- [x] Verify exactly one helper exists per anchor through actual player placement, rotations, flips, direct clone, script build, ghost revival, and construction-robot blueprint placement (verified in-game).
- [x] Verify actual area cloning (headless engine test passed).
- [x] Verify real mining, death and robot removal (player/robot mining verified in-game; death tested headlessly).
- [x] Verify actual robot blueprint placement, including rotated blueprints (verified in-game).
- [x] Verify undo and redo of placement and rotation leave the anchor and helper in the correct state (manually verified in-game).
- [x] Verify player-mining cleanup with an empty undo stack; helper removal must not create an independent undo action.
- [ ] Verify helper interaction restrictions in the client (prototype validation passed).
- [x] Verify loaded prototype power demand, darkness thresholds, light cone, cardinal orientation, and calculated cone-centre displacement (visual alignment and day/night behaviour confirmed in-game).
- [x] Verify the expected cone-centre displacement and lamp-head offsets are applied to all 16 helper prototypes.
- [x] Verify event filters exclude unrelated entities and no tick handler, periodic world scan, or runtime entity search is registered.
- [x] Verify the settings GUI opens only inside the anchor's normal selection box and ignores clicks over GUIs or on visible sprite overhang.
- [x] Run the Factorio 2.1.25 headless CI suite (passed for the current implementation; rerun before merge).

The checks below are historical results for the previous single-entity implementation. The replacement's own headless test run is [46647517081](https://github.com/gbjnewman/pyLights/actions/runs/46647517081). The construction-robot blueprint placement and deconstruction, and save/reload checks, have been verified in-game. Actual whole-area cloning and destruction checks passed in [46804416521](https://github.com/gbjnewman/pyLights/actions/runs/46804416521). Space-platform compatibility testing is deferred.

## Existing implementation automated validation (baseline)

- [x] Run the mod under Factorio 2.1.25 headless.
- [x] Inspect all 16 production directional lamp prototypes.
- [x] Verify each tier's directional cone scale and fixed light size.
- [x] Verify cardinal orientation and centred light-source positions.
- [x] Create all 16 production lamp entities in the headless scenario.
- [x] Exercise the current Rotate handler through all four directions.
- [x] Verify held-item and cursor-ghost guards.
- [x] Verify ordinary entities are unaffected.
- [x] Verify no tick polling is registered.
- [x] Verify all icon and directional artwork files exist and have the expected PNG format and dimensions.
- [x] Verify all 16 lamp prototypes reference the matching off, on, and shadow sprites.
- [x] Verify the shadow image is configured as a shadow layer and each tier uses its intended sprite scale.

## Performance

- [x] Benchmark the previous one-entity implementation as a baseline using a fixed test map and consistent Factorio settings.
- [x] Benchmark the anchor/helper implementation with 100, 500, and 1,000 placed Small floodlights under equivalent conditions.
- [x] Compare total simulation update time, entity update time, script update time and compressed save size.
- [ ] Compare render preparation/render time and client memory overhead where measurable.
- [x] Compare equal powered lamp counts and electrical layouts across identical accelerated day/night cycles; setup verifies power at the initial nighttime save.
- [x] Confirm actual daylight, power-loss and nighttime behaviour in the client.
- [x] Record simulation benchmarks in README.md (raw logs validated; simulation overhead appears acceptable).
- [ ] Evaluate sprite-layer/render overhead before merging.
- [x] Add an enabled-by-default startup setting so players can leave the global renderer search distance unchanged.
- [x] Prepare an isolated graphics benchmark comparing enabled and disabled startup settings.
- [x] Measure the client FPS/render preparation impact of raising the global light renderer search distance from 20 to 128 tiles (1,024-lamp fixed-camera scene; steady 60 FPS in both cases; results recorded in README.md).
- [ ] Reassess extended-search cost on lower-end hardware or dense factories if players report FPS problems.
- [x] Check that event filtering and direct helper references avoid unnecessary Lua work; confirm there are no periodic scans or per-tick updates.

## In-game validation

- [x] Load pinned current Pyanodon public source modules headlessly and run fresh-map floodlight lifecycle tests (CI run 46809487631). Private graphics dependencies are test-only empty metadata placeholders.
- [x] Confirm all four actual post-processed recipes use the intended distribution technologies and ingredients (base and full Py source runs passed).
- [x] User confirms that the in-game testing to date was performed with Pyanodon Hard Mode (pyHM). The standard Py public-source headless integration test is separate.
- [ ] Confirm the placement preview rotates through all four directions when R is pressed while holding the floodlight item.
- [ ] Confirm pressing R over a placed floodlight rotates the visible anchor natively and the helper follows immediately.
- [ ] Confirm all four tiers display the correct north, east, south, and west artwork.
- [x] Reconfirm the beam and physical lamp face the same cardinal direction for every tier after the cone-centre correction.
- [x] Confirm shadows look correct in-game.
- [ ] Check sprite scale, base-to-hitbox alignment, overhang, clipping, and on/off overlay at normal gameplay zoom.
- [x] Confirm the beam source is visually aligned with the physical lamp head for all 16 tier/direction combinations.
- [x] Confirm the lamp switches off during daylight when Always on is disabled.
- [x] Confirm Always on keeps the lamp lit at daylight while still requiring electrical power.
- [x] Confirm Always on persists through rotation and save/reload in-game.
- [x] Confirm daylight shutdown stops electricity consumption.
- [x] Confirm power loss extinguishes the floodlight (verified in-game).
- [x] Reconfirm useful light reach after correcting the cone position for all four tiers; the cone scale and width are unchanged.
- [x] Test two Huge floodlights at opposite edges of the 128-tile ribbon; coverage confirmed.
- [x] Confirm the Huge cone continues to render when its source is outside the viewport (user confirmed).
- [ ] Confirm the 1x1, 2x2, 3x3, and 4x4 placement footprints.
- [x] Confirm blueprints, rotated blueprints, and construction robots place the anchor and create exactly one matching helper (verified in-game).
- [x] Confirm player mining and construction-robot deconstruction remove the helper without leaving an invisible or unselectable entity behind.
- [x] Confirm actual entity death cleans up the helper (headless engine test passed).
- [x] Confirm the helper and anchor remain correctly aligned after save/load (all four tiers tested in-game; subsequent rotation, mining and robot deconstruction also worked).

## Deferred

- [ ] Actual Space Age space-platform compatibility: placement, removal and helper cleanup. The shared callback tests passed; client testing is deferred for now.

## Follow-up

- [x] Review intensity and power consumption against the verified coverage; retain the current 5/20/45/110 kW curve and intensity (Huge has a 37.5% power premium over nominal area scaling).
- [x] Validate Pyanodon and pyHM recipe progression with their actual post-processed technology trees; fix Large's advanced-circuit requirement and standalone Huge's processing-unit requirement in v0.1.14. Retain all other recipes and unlocks.
- [x] Add Hard Mode to pinned-source integration testing and require direct ingredient-producer availability.
- [ ] Remove all proof-of-concept-only prototypes, scripts, and tests before release.
- [x] Update README.md and changelog.txt to describe the anchor/helper implementation and measured headless performance.
- [ ] Finalize documentation after client validation.
