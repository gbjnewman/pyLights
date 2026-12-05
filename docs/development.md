# Development

## Implementation

New placements use an electric-energy-interface proxy configured with the same tier-rated power demand as the finished floodlight and a one-second energy buffer at that load. The buffer is required for the interface to sustain its configured draw; the earlier 1 J buffer capped the displayed consumption at 60 W. It provides Factorio's normal electric-pole coverage preview and is fast-replaced on build by one native LampPrototype; no extra permanent consumer remains. The native lamp draws the tier's full power, owns the off/on artwork, darkness switching and directional beam, and uses the matching tier footprint for collision and selection. Since LampPrototype does not support native rotation, each tier has four cardinal variants; the normal Rotate and Reverse Rotate controls swap the selected lamp between them. The matching selection box keeps the blue electric-coverage outline aligned with the floodlight, while the collision footprint lets a pole power it when any part overlaps the pole's supply area.

Legacy electrical and simple-entity anchors remain available for existing saves and blueprints. Those older anchors continue to use event-managed hidden lamp helpers and Always on settings; there is no tick polling or periodic entity scan. New native placements do not create that extra entity or save-state record.

The all-tier native implementation is merged into `main` (merge commit [`eb8f104`](https://github.com/gbjnewman/pyLights/commit/eb8f10427ff3514098b82edb21f2989223c8665f)). All four tiers have passed in-game validation and the automated Factorio regression suite. Mod Portal publication is a separate release step.

Editable artwork: [Blender models](../blender/README.md). Rendered sprites and icons are in `graphics/`.

## Tests

- [Factorio regression suite](https://github.com/gbjnewman/pyLights/actions/workflows/test.yml): prototypes, recipes, artwork, placement proxies, all 16 native lamp variants, placement, rotation, cloning, cleanup, settings, partial electric-pole coverage for all four footprints, legacy anchor compatibility, blueprint revival, and packaged ZIP validation.
- [Pyanodon integration](https://github.com/gbjnewman/pyLights/actions/workflows/py-integration.yml): standard Py and PyHM with pinned public Lua sources. The private graphics packages are replaced with test-only placeholders for the headless engine. This does not validate graphical rendering. Release candidates also run an actual save upgrade from the published v0.1.14 in all three configurations.
- [Performance benchmark](https://github.com/gbjnewman/pyLights/actions/workflows/performance.yml): simulation overhead on isolated maps.
- In-game PyHM testing confirmed beam alignment in all 16 tier/direction combinations, power loss, Always on, robot placement and removal, undo/redo, save/reload, and Huge off-screen coverage. Space-platform placement and removal are deferred.

Run the automation unit tests with:

```sh
python -m unittest discover -s tests -p 'test_release*.py'
```

## Simulation benchmark

Factorio 2.1.25 headless compares the pre-native anchor/helper implementation at [`543dedd`](https://github.com/gbjnewman/pyLights/commit/543dedd6a7ac461d6c058d95b1552355d0579d00) with the native implementation merged in [`eb8f104`](https://github.com/gbjnewman/pyLights/commit/eb8f10427ff3514098b82edb21f2989223c8665f). Each of the four tiers was tested at 100, 500 and 1,000 lamps, with three 3,600-tick runs per case. All 24 cases completed with 10,800 measured ticks each.

The cases use the same fixed map seed (123456), substation layout and 1 GW power supply. The runner was Ubuntu 26.04 with an Intel Xeon Platinum 8573C (4 cores, 16 GB RAM). Timings are average milliseconds per tick; save sizes are compressed bytes. The table averages each count across all four tiers.

| Lamps per tier | Whole update: legacy → native (ms) | Change | Entity update: legacy → native (ms) | Change | Save: legacy → native (B) | Change |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 0.113733 → 0.108227 | −4.8% | 0.006729 → 0.005297 | −21.3% | 807,157 → 802,314 | −4,843 (−0.6%) |
| 500 | 0.117732 → 0.110400 | −6.2% | 0.011564 → 0.005473 | −52.7% | 828,785 → 809,072 | −19,713 (−2.4%) |
| 1,000 | 0.126920 → 0.110902 | −12.6% | 0.019346 → 0.005493 | −71.6% | 847,796 → 815,371 | −32,425 (−3.8%) |

At 1,000 lamps, all four tiers improved: whole-update time fell by 10.4–13.8%, and entity-update time fell by 69.8–72.5%. The compressed save was about 32.4 KB smaller. Script-update time remained negligible (about 0.00008–0.00010 ms/tick) with no consistent change.

The result supports the architectural change: each new floodlight is one native lamp instead of a visible anchor plus a hidden lamp helper and associated script storage. The largest measured case saves about 16 microseconds of total simulation update time per tick and 13.9 microseconds of entity-update time per tick.

This is a steady-state simulation benchmark: the scenario creates the final entities directly, so it does not time one-off placement-proxy replacement or rotation. Headless Factorio does not render the sprites or lighting, so these results say nothing about GPU frame time or FPS. The isolated map also does not represent a full Py factory; the absolute whole-update saving is small relative to Factorio's 16.67 ms tick budget and should not be presented as a guaranteed UPS increase. [Full benchmark run and downloadable raw results](https://github.com/gbjnewman/pyLights/actions/runs/47345271187).

## Graphics benchmark

The optional extended light rendering distance raises the global search limit from the base game's 20 tiles to at least 128, retaining greater values from other mods. This prevents the Huge beams disappearing when their source is off-screen. The setting is enabled by default and can be disabled in startup settings.

Run with the full Factorio client:

```powershell
python scripts/benchmark_graphics.py "C:\path\to\factorio.exe"
```

This creates fresh isolated nighttime saves, with a fixed camera, 128 Huge floodlights and 896 vanilla lamps; it does not touch personal saves or settings.

Measured on Windows 11, Direct3D 11, Ryzen 5 7600X, Radeon RX 9070 XT, 1920×1080, high graphics, VSync enabled. Medians exclude the first 120 frames; GPU-stage medians use records with nonzero GPU draw and light-composition measurements.

| Metric | Disabled (20 tiles) | Enabled (128 tiles) |
| --- | ---: | ---: |
| Sprite count | 463 | 1,333 |
| Render preparation (ms) | 0.1433 | 0.1483 |
| CPU rendering (ms) | 0.0755 | 0.0989 |
| GPU draw engine (ms) | 0.2009 | 0.2320 |
| GPU light composition (ms) | 0.0576 | 0.0579 |
| Median CPU frame time (ms) | 16.5466 | 16.5370 |

Steady throughput was approximately 60 FPS in both cases. The untrimmed disabled run measured 47.94 FPS because of a single 7.29-second interruption; excluding it and the first 120 frames gives 59.62 versus 60.00 FPS. This does not establish that the setting improves FPS. The underlying architecture's rendering overhead has not been isolated; results do not establish worst-case costs or performance on lower-end hardware. [Raw graphics benchmark results](https://github.com/gbjnewman/pyLights/tree/9cd9c77b41b308299e5a753160807e1f1624e6ec/graphics-benchmark-results-2).
