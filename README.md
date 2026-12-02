# pyLights

[![Factorio Tests](https://github.com/gbjnewman/pyLights/actions/workflows/test.yml/badge.svg)](https://github.com/gbjnewman/pyLights/actions/workflows/test.yml)
[![Pyanodon integration](https://github.com/gbjnewman/pyLights/actions/workflows/py-integration.yml/badge.svg)](https://github.com/gbjnewman/pyLights/actions/workflows/py-integration.yml)

Directional electric floodlights for Factorio 2.1, with four sizes intended for large factory layouts and ribbon worlds.

## Usage and compatibility

- Place and rotate each floodlight using the normal Rotate control before or after placement.
- The lamp turns on automatically in darkness when powered; open its settings and enable **Always on** if needed.
- To opt out of extended light rendering distance, disable the startup setting of that name and restart Factorio. Long beams can then disappear while their source is off-screen.
- Tested with Factorio 2.1.25, standalone and with standard Pyanodon and Pyanodon Hard Mode 1.3.39. Pyanodon is optional.
- Actual Space Age space-platform placement and removal remain unverified; support is not claimed.

Install a built ZIP by placing it in the Factorio mods directory without extracting it.

## Tiers

| Tier | Placement footprint | Lamp-head layout | Directional cone scale | Light size | Power while on |
| --- | ---: | ---: | ---: | ---: | ---: |
| Small | 1x1 | 1x1 | 2.5 | 2 | 5 kW |
| Medium | 2x2 | 2x1 | 5 | 2 | 20 kW |
| Large | 3x3 | 3x1 | 7.5 | 2 | 45 kW |
| Huge | 4x4 | 4x1 | 10 | 2 | 110 kW |

The lamp-head layout describes the number of heads in one horizontal row. It is separate from the placement footprint, which remains 1x1, 2x2, 3x3, and 4x4.

## Graphics

Each tier has a 256x256 transparent PNG icon under `graphics/icons/`. The icons use the corresponding east-facing, unlit (`east-off`) world sprite for the one-, two-, three-, or four-head design. They are used by the inventory item and recipe.

The editable Blender source models are:

- `blender/floodlight-small.blend`
- `blender/floodlight-medium.blend`
- `blender/floodlight-large.blend`
- `blender/floodlight-huge.blend`

Rendered in-world artwork is stored under `graphics/entity/floodlight/<tier>/`. Each tier has north, east, south, and west renders, with separate `off`, `on`, and `shadow` PNGs. All 48 rendered files are 256x256 RGBA images.

## Direction and lighting

Each placed floodlight consists of two Factorio entities:

- A visible `simple-entity-with-owner` anchor, using the four-way off artwork and shadow.
- An internal native `lamp` helper, using the matching directional light definition and on artwork.

The existing Small, Medium, Large, and Huge items place the visible anchor directly. The anchor supports native four-direction placement, so the placement preview responds to Factorio's normal Rotate control. After placement, Factorio rotates the anchor itself; the mod listens for the native rotation event and replaces only the internal lamp helper.

The helper is not selectable, mineable, deconstructable, blueprintable, colliding, or damageable; the visible anchor takes damage. It has no player-facing item. Its off picture is transparent, so the anchor supplies the unlit body and shadow. When powered, the helper draws the matching on artwork over the anchor.

Using Factorio's built-in `open-gui` control on a placed floodlight opens its settings panel (left-click by default). The interaction uses the anchor's normal selection box and respects the player's control binding; visible sprite overhang outside that box is not clickable. The **Always on** checkbox controls the hidden lamp's native `always_on` property. It bypasses the darkness threshold, but the lamp still requires electrical power. The setting is retained when the helper is replaced during rotation or when the floodlight is cloned.

The helper-to-anchor relationship is stored by anchor unit number. Build, rotation, flip, clone, blueprint-settings, teleport, mining, death, and destruction events maintain the relationship. The destruction registration remains active while the helper is replaced during rotation. Area cloning discards independently cloned helpers so each cloned anchor has exactly one tracked lamp.

The runtime is event-driven. There is no `on_tick` handler, periodic entity scan, or runtime `find_entities_filtered` call. Normal helper updates and cleanup use stored references. Build and removal events are filtered to pyLights anchor names. Rotation and flip events do not support the same entity-name filters, so their handlers perform a constant-time name lookup.

## Light definition

The cone scales are proportional to each tier's footprint. They scale the vanilla directional `light-cone.png` sprite; they are not tile distances. The `LightDefinition.size` remains 2. Increasing that value does not produce the same directional beam as scaling the cone sprite.

The oriented light shift moves the centre of the cone texture, not its narrow tip. Comparison of in-game screenshots showed that the tip was approximately 6.2 tiles behind the centre for each unit of cone scale. A nominal 6.25-tile forward displacement per unit of scale placed the cone in front of the lamp, but the next screenshots showed a dark gap due to the texture's gradual fade-in. The centre now moves forward by 5.75 tiles per unit of scale, allowing 0.5 tiles per unit to overlap the lamp face, plus tier- and facing-specific lamp-head pixel offsets converted to tiles using the body sprite scale. The visible lamp-face offsets are measured from the lit artwork; north-facing values are estimates because the faces are hidden. The user confirmed visual alignment for Small in all directions and for Medium, Large and Huge facing east, south or west. Their north-facing beams were slightly right of centre, so those three variants have a measured leftward calibration of 0.25, 0.375 and 0.5 tiles respectively. The adjusted north-facing variants were subsequently confirmed in-game; visual beam alignment is now verified for all 16 combinations.

## Day/night and power

The helper uses Factorio's native `lamp` prototype:

- The engine switches it on and off using the native darkness thresholds unless Always on is enabled.
- Electricity is drawn only while the lamp is on.
- Power demand is handled by the electric network.
- The visible anchor has no separate energy source or power demand.

## Technology and recipes

When the Pyanodon electric-energy-distribution technologies are present, the tiers unlock at Electric Energy Distribution 1 through 4. The optional `pypostprocessing` dependency orders pyLights after installed Pyanodon modules; pyLights remains usable without Pyanodon. The v0.1.14 balance review aligns recipes with the materials available at their designated unlocks.

In a base-game installation, tiers without a matching distribution technology fall back to the latest available distribution technology. Large and Huge use Pyanodon materials when those items are present; otherwise they use base-game ingredients.

### Verified Pyanodon and Hard Mode integration

The [Pyanodon public-source integration test](https://github.com/gbjnewman/pyLights/actions/runs/46809487631) loaded the official full modpack's nine public Lua components at the pinned commits in `scripts/prepare_py_source_test.py` using Factorio 2.1.25. Py's real post-processing technology cache was applied. The private graphics packages were represented by empty, test-only metadata mods because the headless engine does not render their assets. This validates data-stage and fresh-map lifecycle compatibility of those sources; it is not a full portal-package graphical client test. The user has confirmed that their in-game testing to date was performed with Pyanodon Hard Mode (pyHM). For v0.1.14, separate headless tests loaded the same pinned Py sources with pyhardmode 1.3.39 and enable-all-feature-flags 1.1.0, applying Hard Mode's own technology cache with default settings. Optional non-required mods such as AAI Loaders and PyBlock were not included. All four floodlight recipes use the same ingredients and research unlocks in standard Py and Hard Mode.

| Tier | Final technology | Highest required science pack | Final ingredients |
| --- | --- | --- | --- |
| Small | Electric Energy Distribution 1 | Py science pack 1 | 8 steel plates, 5 small parts 1, 5 electronic circuits, 10 copper cables |
| Medium | Electric Energy Distribution 2 | Logistic | 16 steel plates, 10 small parts 1, 10 electronic circuits, 20 copper cables |
| Large | Electric Energy Distribution 3 | Py science pack 2 | 10 refined concrete, 8 stainless steel, 5 nexelit plates, 15 electronic circuits |
| Huge | Electric Energy Distribution 4 | Chemical | 20 refined concrete, 20 stainless steel, 15 nexelit plates, 10 advanced circuits |

All four recipe unlocks are unique, and the expected ingredients exist in the loaded prototypes. Pyanodon Petroleum Handling's global replacement of iron gears with small parts 1 is intentional. All 16 floodlight helper prototypes and fresh-map in-engine lifecycle tests passed with the Py sources. The [v0.1.14 regression suite](https://github.com/gbjnewman/pyLights/actions/runs/46814664471) and [standard Py and Hard Mode source integration](https://github.com/gbjnewman/pyLights/actions/runs/46814664388) passed.

### Balance review (v0.1.14)

The loaded standard Py and Hard Mode technology trees both showed that Distribution 3 does not require Basic Electronics, which unlocks advanced circuits. Large now uses 15 electronic circuits instead of 5 advanced circuits, matching the 5/10/15 electronic-circuit progression from Small through Large. Huge retains 10 advanced circuits at Distribution 4, where Basic Electronics is already a prerequisite. The metal and concrete quantities are unchanged. Standalone Huge uses 20 advanced circuits rather than 20 processing units, making it craftable at its existing Distribution 2 unlock and retaining the doubling of standalone Large's ingredient quantities.

The final data dumps passed direct producer-availability checks for every recipe ingredient in standalone, standard Py and Hard Mode; the regression script now treats a missing direct producer in an unlock's prerequisite chain as a failure. This checks recipe and research availability, not total raw-material costs, every upstream production route or optional third-party mod combination.

Power remains at 5/20/45/110 kW. The cone texture scales 2.5/5/7.5/10 imply relative nominal area ratios of 1/4/9/16. Small, Medium and Large therefore have constant power per nominal area; Huge consumes 37.5% more than the area-proportional 80 kW, a premium for its long reach and reduced number of installations. These are relative geometric estimates, not measurements of equally illuminated terrain. No beam geometry, intensity, rendering distance, collision boxes, graphics, or runtime behaviour changed.

The Pyanodon source integration workflow checks both standard Py and Hard Mode using pinned public sources and the built release ZIP. The same direct recipe and geometry checks and fresh-map lifecycle tests apply to both configurations.

## Automated validation

GitHub Actions runs Factorio 2.1.25 headless and checks:

- All four player-facing items place the correct native-rotatable anchor.
- All four anchors use the correct cardinal off and shadow artwork.
- All 16 internal lamp helpers use the matching lit artwork.
- All 16 helpers retain their tier power demand, darkness thresholds, cone scales, and cardinal orientations, with forward cone-centre displacement and lamp-head offsets scaled to the matching artwork.
- Placement and native rotation work through all four directions for every tier.
- Exactly one helper is maintained through placement, rotation, flipping, direct anchor cloning, and script-raised builds and ghost revival.
- The registered player-mining, robot-mining and space-platform-mining callbacks are tested directly, including player mining with an empty undo queue; script-raised destruction is also exercised.
- Engine-driven whole-area cloning for all four tiers retains one helper per anchor and copies Always on.
- Lethal damage cannot destroy a private lamp; actual anchor death and deferred object-destruction events remove helpers and their records.
- Placement and rotation helper changes are grouped with their corresponding undo actions; undo and redo playback for placement and rotation have been verified in-game.
- Actual construction-robot placement from normal and rotated blueprints, plus robot deconstruction, have been verified in-game.
- Save/reload has been verified in-game for all four tiers; anchors and helpers remained aligned and functional after loading, including subsequent rotation, mining and robot deconstruction.
- Helper prototypes are non-selectable, non-minable, non-blueprintable, and non-colliding.
- The runtime has no custom Rotate input, tick polling, or periodic entity scans.
- Using Factorio's built-in Open GUI control on an anchor inside its normal selection box opens the settings GUI; clicks over GUIs or outside the selection box do not open it. The Always on checkbox updates the hidden lamp and survives helper replacement during rotation.
- All four icon files and all 48 directional artwork files exist and have the expected PNG dimensions and RGBA format.

Headless Factorio validates prototype loading and runtime Lua behaviour, not rendering. In-game beam alignment, direction, reach and width have been confirmed for all 16 tier/direction combinations. Day/night switching, Always on behaviour, electrical shutoff during daylight, and setting persistence through rotation and save/reload have also passed in-game checks. Huge floodlight coverage across the 128-tile ribbon was confirmed; the off-screen beam visibility was subsequently confirmed after the renderer limit adjustment.

## Performance

Factorio's vanilla global light renderer search distance is 20 tiles. The Huge cone can extend approximately 122 tiles from its source, so pyLights defaults to raising `light_renderer_search_distance_limit` to at least 128 in `data-final-fixes.lua`, without lowering a larger value set by another mod. **Settings → Mod settings → Startup → Extended light rendering distance** can be unchecked if this affects FPS. Restart Factorio to apply the change. When disabled, pyLights leaves the engine's existing value unchanged (20 tiles in the base game); long beams can again disappear when their source is off-screen. This prevents the renderer from excluding distant light sources that may still illuminate the viewport. It is a global rendering setting, not a per-lamp setting; larger search regions may increase render preparation time and FPS cost. No extra runtime entities, recurring Lua work or beam geometry changes are introduced. Headless benchmarks do not measure this rendering cost, and off-screen Huge illumination has been confirmed in-game. The graphical-client measurement is recorded below.

The new architecture uses one additional simple entity per placed floodlight. The native lamp remains the only light source and power consumer. The additional entity adds entity-manager and memory/save-state overhead; the Lua runtime adds no per-tick work.

A headless benchmark compares the pinned previous implementation (`441e7d1`) with the anchor/helper arrangement at 100, 500, and 1,000 floodlights. This isolates simulation/entity-manager overhead. It does not measure GPU rendering cost; the architecture-only graphical overhead has not been isolated. Actual construction-robot blueprint placement (including rotated blueprints) and robot deconstruction have been verified in-game. Save/reload has been verified in-game for all four tiers, including subsequent rotation, mining and robot deconstruction. Area cloning, helper damage protection, anchor death and actual object-destruction callbacks passed the headless regression suite. Actual space-platform compatibility testing is deferred.

### Measured headless performance

Factorio 2.1.25, pinned previous implementation `441e7d1` and current v0.1.14 implementation `ebdcb67`. The [earlier benchmark](https://github.com/gbjnewman/pyLights/actions/runs/46647517102) used commit `49676eb`. Each case uses a fixed-seed lab map, identical placement and electric grid, 100, 500 or 1,000 Small north-facing floodlights, and a 1,200-tick day/night cycle. The setup asserts the expected number of powered native lamps. Each save was benchmarked three times for 3,600 ticks. The earlier benchmark summary parser was subsequently fixed. The latest [v0.1.14 benchmark](https://github.com/gbjnewman/pyLights/actions/runs/46814664361) completed successfully, and the table reports means from 10,800 validated samples per case. All times are milliseconds per tick; save sizes are compressed bytes.

| Lamps | Old update | New update | Old entity | New entity | Old script | New script | Old save (B) | New save (B) |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 0.090393 | 0.088567 | 0.004465 | 0.004324 | 0.000063 | 0.000066 | 801,314 | 804,761 |
| 500 | 0.088200 | 0.095880 | 0.004437 | 0.004640 | 0.000063 | 0.000066 | 807,401 | 822,658 |
| 1000 | 0.088898 | 0.098019 | 0.004271 | 0.004745 | 0.000062 | 0.000084 | 814,145 | 838,652 |

At 1,000 lamps, the measured total update difference is about +0.0091 ms/tick and the compressed save is 24,507 bytes larger. Script timing includes all active scripts, not just pyLights. The measured simulation cost is small relative to the 16.67 ms/tick budget for 60 UPS, but these are single-runner, isolated-map results with timing variability, not a guarantee for a large Pyanodon factory. This simulation benchmark does not isolate rendering overhead from the anchor/helper architecture; the client comparison below measures only the extended search distance. See TODO.md for remaining checks.

### Client graphics benchmark

The isolated benchmark compares the extended-distance startup setting off and on using Factorio's `--benchmark-graphics` and `--output-perf-stats` options. It creates fresh fixed-seed nighttime saves with 128 Huge floodlights, 896 vanilla lamps and a fixed camera; each case runs for 1,800 ticks at 1920×1080 with the same graphics preset. No personal saves, mods or player configuration are touched. Run from the repository with the full Factorio 2.1.25 client:

```powershell
python scripts/benchmark_graphics.py "C:\path\to\Factorio\bin\x64\factorio.exe"
```

The output directory must not already exist. Compare the `off` and `on` graphics logs and `render-stats.txt` files (FPS, frame timing, render preparation and render cost where reported). This is a synthetic stress scene, not a Pyanodon megabase; results depend on GPU, CPU, display and settings. CI validates the scene and both startup setting values headlessly, but cannot measure graphical performance.

#### Measured extended-search rendering performance

Factorio 2.1.25 (Windows 11, Direct3D 11, Ryzen 5 7600X, Radeon RX 9070 XT), 1920×1080, high graphics preset, VSync enabled. The [raw results](https://github.com/gbjnewman/pyLights/tree/9cd9c77b41b308299e5a753160807e1f1624e6ec/graphics-benchmark-results-2) contain 1,777 disabled and 1,800 enabled frame records. The generated benchmark directory has been removed from the live checkout; the pinned commit preserves the raw results. Both saves used the same 1,024 powered lamps (128 Huge, 896 vanilla). The actual persisted startup settings were verified to be disabled and enabled respectively. The table reports medians after excluding the first 120 frames; GPU-stage medians use records with nonzero GPU draw and light-composition measurements.

| Metric | Disabled (20 tiles) | Enabled (128 tiles) |
| --- | ---: | ---: |
| Sprite count | 463 | 1,333 |
| Render preparation (ms) | 0.1433 | 0.1483 |
| CPU rendering (ms) | 0.0755 | 0.0989 |
| GPU draw engine (ms) | 0.2009 | 0.2320 |
| GPU light composition (ms) | 0.0576 | 0.0579 |
| Median CPU frame time (ms) | 16.5466 | 16.5370 |

Untrimmed frame throughput (frame records divided by summed CPU frame duration) was 47.94 FPS disabled and 59.99 FPS enabled. The disabled run had an isolated 7.29-second frame interruption, not explained by its measured rendering work; after excluding only that interruption and the first 120 frames, throughput is 59.62 FPS disabled and 60.00 FPS enabled. This is a sensitivity analysis, not evidence that enabling the setting improves FPS. Both cases were essentially 60 FPS in steady gameplay. Initial program VRAM usage was 1,569.06 MB disabled and 1,568.81 MB enabled; these figures precede map loading and do not establish gameplay memory overhead.

The enabled search processes roughly 2.88 times as many sprites in this scene, but median CPU rendering increased by only 0.0234 ms and median GPU draw time by only 0.0311 ms. No sustained FPS reduction was observed on this hardware. Keep the setting enabled by default and retain the opt-out. This is one paired run at a fixed camera and a single graphics configuration; it does not establish worst-case costs on a dense Pyanodon factory, weaker hardware, or other zoom levels. CPU and GPU stages can overlap; their times must not be summed as a direct FPS penalty.


## Build the release ZIP

From the repository root, using Python 3:

```sh
python scripts/package_mod.py
```

The script writes `dist/pylights_<version>.zip`, taking the version from `info.json` and checking it against `changelog.txt`. Only the release files are included: Factorio metadata, thumbnail, changelog, Lua code, locale, rendered PNGs, and the opt-in `tests/lighting.lua` module required for directly testing the same archive with Factorio's headless test flag. The latter is not loaded during ordinary gameplay. The editable Blender models, developer scripts, generated saves, graphics benchmark results, and CI configuration are excluded. If a LICENSE file exists, it is included.

The Factorio regression workflow builds, tests and uploads the ZIP as the `pylights-release` artifact. The Py/PyHM integration workflow independently tests the packaged mod with the pinned sources. The testing workflow produces a candidate archive; only the release workflow publishes a mod portal release.

## License

MIT. See [LICENSE](LICENSE).


## Automated releases and Mod Portal information

Set the following repository Actions secrets in GitHub Settings (never commit API keys to the repository):

| Secret | Factorio API permission |
| --- | --- |
| `FACTORIO_MOD_API_KEY` | ModPortal: Upload Mods — upload subsequent versions |
| `FACTORIO_MOD_EDIT_API_KEY` | ModPortal: Edit Mods — update listing details and add gallery images |
| `FACTORIO_MOD_PUBLISH_API_KEY` | ModPortal: Publish Mods — optional, for the first publication only |

Create keys at [factorio.com/profile](https://factorio.com/profile). The first listing may instead be created manually.

### Release a version

1. Open **Actions → Release pyLights → Run workflow** on main.
2. Choose `current` for the first publication or to retry a recorded version; choose `patch`, `minor` or `major` for a new release. For a new version, the changelog is generated from commit subjects since the previous version tag (or the last change to info.json if no tag exists). Optionally enter explicit release notes, one per line.
3. Leave **publish** unchecked for a build/test preview. Check it only when ready to publish. For a new mod listing, also check **create_on_portal** and configure the Publish Mods secret. For subsequent updates, leave it unchecked.
4. Standalone, standard Py and PyHM jobs test the same candidate ZIP. Each must pass before any publication. An unavailable pinned dependency also blocks publication; retry when the host recovers.
5. When publishing, the workflow checks the portal version and credentials, commits the tested version/changelog to main, creates its Git tag, uploads the ZIP, verifies the portal release and creates the matching GitHub release. Optionally check **update_information** to sync listing details after upload.

If a portal upload or GitHub release step fails after the version/tag is recorded, run the workflow again with `current` before merging more changes. It will reuse the recorded version and refuse to replace an already published version with different ZIP contents. If the portal already contains an identical archive, upload is skipped. Do not bump the version just to retry a network failure. A manually published first version with different ZIP bytes should be followed by a new version rather than overwritten.

### Information-only updates

Edit `portal/description.md`, `portal/faq.md`, and `portal/metadata.json`; the title and short description come from `info.json`. Run **Actions → Update Mod Portal information** on main, previewing first and selecting **apply** when ready. This does not change the version, publish a ZIP, or modify releases. Optionally provide the path to an existing PNG or JPEG under `portal/` to add a gallery image; the workflow never removes or reorders existing images.

The changelog is part of the release ZIP and is updated through the release workflow, not the separate listing-information API.
