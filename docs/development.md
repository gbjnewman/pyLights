# Development

## Implementation

New placements use an electric-energy-interface anchor with a 1W placement-preview demand so Factorio can show electric-pole coverage while the item is in the cursor. The build handler sets the placed interface demand to zero; the hidden native lamp remains the sole power consumer. Original simple-entity anchors remain available for existing saves and blueprints. Each rotatable floodlight uses an internal native lamp helper. Each helper provides a soft point glow at the lamp head, scaled with the rendered lamp artwork (Small 12, Medium 18, Large 24, Huge 30; intensity 0.4), and the directional beam, alongside electricity and darkness thresholds. The hidden lamp shares the visible anchor's collision footprint and selection box, with an empty collision mask. The matching selection box keeps the blue electric-coverage outline aligned with the visible floodlight, while the collision footprint lets a pole power it when any part overlaps the pole's supply area. Helper management is event-driven; there is no tick polling or periodic entity scan. The extra anchor adds entity and save-state overhead.

The `experiment/native-lamp-small` branch tests a single-entity alternative for Small only. The electric interface is used as a temporary placement proxy, then replaced by one native lamp that draws the full 5 kW and owns its on/off graphics and lighting. Because LampPrototype cannot be rotated by Factorio, the trial uses four directional lamp prototypes and links the normal Rotate controls to variant replacement. The other tiers and existing placed floodlights retain the current implementation. This is a reversible experiment, not a release change.

Editable artwork: [Blender models](../blender/README.md). Rendered sprites and icons are in `graphics/`.

## Tests

- [Factorio regression suite](https://github.com/gbjnewman/pyLights/actions/workflows/test.yml): prototypes, recipes, artwork, electrical placement anchors, placement, rotation, cloning, cleanup, settings, partial electric-pole coverage for all four floodlight sizes, and packaged ZIP (including graphics extracted from the archive).
- [Pyanodon integration](https://github.com/gbjnewman/pyLights/actions/workflows/py-integration.yml): standard Py and PyHM with pinned public Lua sources. The private graphics packages are replaced with test-only placeholders for the headless engine. This does not validate graphical rendering. Release candidates also run an actual save upgrade from the published v0.1.14 in all three configurations.
- [Performance benchmark](https://github.com/gbjnewman/pyLights/actions/workflows/performance.yml): simulation overhead on isolated maps.
- In-game PyHM testing confirmed beam alignment in all 16 tier/direction combinations, power loss, Always on, robot placement and removal, undo/redo, save/reload, and Huge off-screen coverage. Space-platform placement and removal are deferred.

Run the automation unit tests with:

```sh
python -m unittest discover -s tests -p 'test_release*.py'
```

## Simulation benchmark

Factorio 2.1.25, fixed-seed maps with 100, 500, or 1,000 Small floodlights. Three runs of 3,600 ticks per case compare the old implementation (`441e7d1`) with v0.1.14 (`ebdcb67`). Mean times are milliseconds per tick; save sizes are compressed bytes.

| Lamps | Old update | New update | Old entity | New entity | Old script | New script | Old save (B) | New save (B) |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 0.090393 | 0.088567 | 0.004465 | 0.004324 | 0.000063 | 0.000066 | 801,314 | 804,761 |
| 500 | 0.088200 | 0.095880 | 0.004437 | 0.004640 | 0.000063 | 0.000066 | 807,401 | 822,658 |
| 1000 | 0.088898 | 0.098019 | 0.004271 | 0.004745 | 0.000062 | 0.000084 | 814,145 | 838,652 |

At 1,000 lamps, the update overhead was about 0.0091 ms/tick and the save grew by 24,507 bytes. These are isolated headless results, not graphical measurements or a guarantee for large factories. [Full benchmark run](https://github.com/gbjnewman/pyLights/actions/runs/46814664361).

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
