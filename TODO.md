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

- [x] Add tier-specific 64x64 icons for inventory items, recipes, and directional lamp prototypes.
- [ ] Produce and integrate a correctly north-facing Huge in-world sprite set: unlit body, illuminated lamp-face overlay, and separate shadow.
- [ ] Complete the remaining three Huge orientations and the Small, Medium, and Large tier sprites.

### Approved design reference

Use the existing repository icons as the canonical artwork reference:

- `graphics/icons/floodlight-small.png`: one floodlight head.
- `graphics/icons/floodlight-medium.png`: two floodlight heads.
- `graphics/icons/floodlight-large.png`: three floodlight heads.
- `graphics/icons/floodlight-huge.png`: a 3x3 nine-panel floodlight array.

The in-world buildings must reproduce these exact tier designs and their shared visual language: compact industrial mounting/base, blue-grey metal framework, yellow lamp housings, bright pale lamp faces, and the existing isometric pixel-art treatment. Preserve the proportions and construction cues shown in the icons. Do not substitute poles, stadium towers, or a different floodlight concept.

The icons are design references, not finished map sprites. Do not simply enlarge the 64x64 UI icons for use on the map; create appropriately detailed in-world artwork that looks like the same objects at normal gameplay zoom.

A cardinal direction is the direction the lamp-face normal points in map coordinates. Do not treat the icon's three-quarter camera angle as a cardinal direction. Keep the Factorio map camera fixed and rotate the floodlight itself around its vertical axis to produce each directional sprite.

### Production workflow

1. **Establish the sprite layout.** Work out the in-game pixel dimensions, origin/shift, transparent margins, and overhang for each footprint. Keep the artwork visually centred on the existing 1x1, 2x2, 3x3, and 4x4 entities.
2. **Build one representative tier first.** Produce the Huge tier facing north as the first full-quality implementation because its 3x3 lamp array contains the most complex reference design. The lamp-face normal must point to map north; do not copy the UI icon's three-quarter viewing angle. Keep the Factorio map camera fixed. Integrate it and inspect it at normal gameplay zoom before producing the remaining assets.
3. **Render separate visual layers.**
   - `picture_off`: the physical floodlight structure in its unlit state.
   - Shadow: a separately rendered shadow layer where it improves the result, using Factorio's shadow rendering support.
   - `picture_on`: only the lamp-face/emissive overlay needed to show the lamps illuminated. Factorio's native oriented `light` remains responsible for the directional beam; do not paint the beam into the building artwork.
4. **Produce cardinal orientations.** Create north, east, south, and west artwork for each tier, matching the direction of the physical lamp heads to the existing beam direction. Render the same model with the Factorio camera fixed while rotating the floodlight itself around its vertical axis. These must be four map-facing orientations, not four camera viewpoints of a stationary object. Reuse or mirror an image only where the model is genuinely symmetrical and the result remains visually correct.
5. **Complete the remaining tiers.** Produce Small, Medium, and Large using the same materials, perspective, pixel treatment, mounting language, and rendering setup as the approved Huge implementation. Keep their one-, two-, and three-head arrangements from the reference icons.
6. **Integrate without redesigning gameplay.** Replace the shared vanilla lamp artwork in `prototypes/floodlight.lua` with tier- and direction-specific sprite definitions. Keep recipes, technology, footprints, power use, light-cone scaling, day/night switching, and the event-driven rotation implementation unchanged.
7. **Check visual quality in Factorio.** Inspect all four tiers at normal gameplay zoom, in all four directions, both on and off, against dark and ordinary terrain. Check alignment, shadow placement, lamp-head direction, clipping, transparency, and how the artwork sits within the existing selection/placement footprint.
8. **Check asset and prototype cost.** Keep transparent margins and sprite dimensions no larger than needed. Avoid redundant layers and duplicate directional assets where symmetry makes reuse safe. Do not add per-tick scripts, extra entities, or runtime rendering objects for the artwork.
9. **Automate what can be checked.** Extend prototype validation to verify every referenced sprite path and expected tier/direction assignment. Keep the existing Factorio headless regression tests. Treat graphical inspection as a separate required check: headless tests cannot confirm the rendered appearance.

### Graphics acceptance criteria

- [ ] The four placed buildings are recognisably the same designs as the four existing repository icons.
- [ ] The Small, Medium, Large, and Huge head counts are respectively one, two, three, and nine.
- [ ] Each directional sprite has its lamp-face normal pointing in the corresponding map direction; the UI icon's viewing angle is not treated as north.
- [ ] All 16 tier/direction variants use the correct artwork and face the same direction as their native light beam.
- [ ] The physical structure, shadow, and illuminated lamp faces read correctly at normal gameplay zoom.
- [ ] No sprite is clipped, unexpectedly offset, or visually detached from its building footprint.
- [ ] The directional beam remains Factorio's native oriented light, not part of the sprite.
- [ ] Existing gameplay behaviour and the no-tick-polling performance design remain unchanged.
- [ ] Automated prototype checks pass and all 16 variants receive graphical in-game inspection.

## Follow-up

- [ ] Tune light intensity and power consumption from in-game results.
- [ ] Review Pyanodon recipe balance after testing.
