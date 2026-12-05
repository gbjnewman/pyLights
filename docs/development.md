# Development

## Implementation

New placements use an electric-energy-interface proxy configured with the floodlight's tier-rated power demand and a one-second energy buffer at that load. The buffer lets the interface sustain its configured draw; the previous 1 J buffer capped displayed consumption at 60 W. The proxy provides Factorio's normal electric-pole coverage preview and is fast-replaced on build by one native lamp. On this normal path, no extra permanent consumer or hidden lamp helper remains. If fast replacement fails, the proxy is zeroed and the legacy helper path remains as a fallback, with the hidden lamp as the sole consumer.

The native lamp owns the off/on artwork, darkness switching, directional beam, collision footprint and selection box. Each size has four cardinal variants because Factorio's lamp prototype does not support native rotation; the normal Rotate and Reverse Rotate controls switch between them. The proxy and finished lamp share the same footprint, keeping the blue electric-coverage outline aligned with the building.

Legacy electrical and simple-entity anchors remain available for existing saves and blueprints. They continue to use event-managed hidden lamp helpers and the Always on setting. New placements do not use that helper architecture or its associated save-state records.

The all-tier native implementation is merged into `main` (merge commit [`eb8f104`](https://github.com/gbjnewman/pyLights/commit/eb8f10427ff3514098b82edb21f2989223c8665f)). All four tiers have passed in-game validation and the automated Factorio regression suite.

Editable artwork: [Blender models](../blender/README.md). Rendered sprites and icons are in `graphics/`.

## Tests

- [Factorio regression suite](https://github.com/gbjnewman/pyLights/actions/workflows/test.yml): prototypes, recipes, artwork, placement proxies and their runtime buffers, all 16 native lamp variants, placement, rotation, cloning, cleanup, settings, partial electric-pole coverage for all four footprints, legacy anchor compatibility, blueprint revival and packaged ZIP validation.
- [Pyanodon integration](https://github.com/gbjnewman/pyLights/actions/workflows/py-integration.yml): standard Py and PyHM with pinned public Lua sources. Private graphics packages are replaced with test-only placeholders for the headless engine; this does not validate graphical rendering.
- Release candidates are tested against the latest published save in standalone, Py and PyHM. The upgrade test checks researched tiers, placed legacy floodlights, their directional helper entities and default Always on state. The regression suite also exercises the earlier v0.1.14 research migration.
- [Performance benchmark](https://github.com/gbjnewman/pyLights/actions/workflows/performance.yml): simulation overhead on isolated maps.
- In-game PyHM testing confirmed beam alignment in all 16 tier/direction combinations, power loss, Always on, robot placement and removal, undo/redo, save/reload and Huge off-screen coverage. Space-platform placement and removal are deferred.

Run the release automation unit tests with:

```sh
python -m unittest discover -s tests -p 'test_release*.py'
```

## Simulation benchmark

Factorio 2.1.25 headless compares the pre-native anchor/helper implementation at [`543dedd`](https://github.com/gbjnewman/pyLights/commit/543dedd6a7ac461d6c058d95b1552355d0579d00) with the native implementation. Each of the four tiers was tested at 100, 500 and 1,000 lamps, with three 3,600-tick runs per case. All 24 cases completed with 10,800 measured ticks each.

The cases use the same fixed map seed (123456), substation layout and 1 GW power supply. The runner was Ubuntu 26.04 with an Intel Xeon Platinum 8573C (4 cores, 16 GB RAM). Timings are average milliseconds per tick; save sizes are compressed bytes. The table averages each count across all four tiers.

| Lamps per tier | Whole update: legacy → native (ms) | Change | Entity update: legacy → native (ms) | Change | Save: legacy → native (B) | Change |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 0.070034 → 0.071352 | +1.9% | 0.003150 → 0.002520 | −20.0% | 807,182 → 802,372 | −4,810 (−0.6%) |
| 500 | 0.073057 → 0.070436 | −3.6% | 0.005907 → 0.002557 | −56.7% | 828,794 → 809,256 | −19,538 (−2.4%) |
| 1,000 | 0.077772 → 0.070367 | −9.5% | 0.011248 → 0.002543 | −77.4% | 847,901 → 815,318 | −32,583 (−3.8%) |

At 1,000 lamps, all four tiers improved: whole-update time fell by 7.8–11.6%, and entity-update time fell by 76.8–77.9%. The compressed save was about 32.6 KB smaller. Script-update time remained negligible (0.000039–0.000061 ms/tick), with no consistent change.

The result supports the architectural change: new floodlights are one native lamp instead of a visible anchor plus a hidden lamp helper and associated script storage. In the largest measured case, total simulation update time fell by about 7.4 microseconds per tick and entity-update time by about 8.7 microseconds per tick.

This is a steady-state simulation benchmark: the scenario creates the final entities directly, so it does not time one-off placement-proxy replacement or rotation. Headless Factorio does not render sprites or lighting, so these results say nothing about GPU frame time or FPS. At 100 lamps, average whole-update time was 1.9% higher with the native implementation; at 500 and 1,000 lamps it was lower. The isolated map does not represent a full Py factory, and these results should not be presented as a guaranteed UPS increase. [Latest benchmark run](https://github.com/gbjnewman/pyLights/actions/runs/47480553313) · [Raw benchmark results](https://github.com/gbjnewman/pyLights/actions/runs/47480553313/artifacts/15914904830).

## Graphics benchmark

The optional extended light rendering distance raises the global search limit from the base game's 20 tiles to at least 128, retaining greater values from other mods. This prevents Huge beams disappearing when their source is off-screen. The setting is enabled by default and can be disabled in startup settings.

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

Steady throughput was approximately 60 FPS in both cases. The untrimmed disabled run measured 47.94 FPS because of a single 7.29-second interruption; excluding it and the first 120 frames gives 59.62 versus 60.00 FPS. This does not establish that the setting improves FPS. The underlying architecture's rendering overhead has not been isolated; results do not establish worst-case costs or performance on lower-end hardware. [Graphics benchmark results](https://github.com/gbjnewman/pyLights/tree/9cd9c77b41b308299e5a753160807e1f1624e6ec/graphics-benchmark-results-2).
