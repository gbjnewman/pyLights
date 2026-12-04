# Development

## Implementation

New placements use an electric-energy-interface proxy with a 1W demand while the item is in the cursor. It provides Factorio's normal electric-pole coverage preview and is fast-replaced on build by one native LampPrototype; no visible anchor or hidden helper remains. The native lamp draws the tier's full power, owns the off/on artwork, darkness switching and directional beam, and uses the matching tier footprint for collision and selection. Since LampPrototype does not support native rotation, each tier has four cardinal variants; the normal Rotate and Reverse Rotate controls swap the selected lamp between them. The matching selection box keeps the blue electric-coverage outline aligned with the floodlight, while the collision footprint lets a pole power it when any part overlaps the pole's supply area.

Legacy electrical and simple-entity anchors remain available for existing saves and blueprints. Those older anchors continue to use event-managed hidden lamp helpers and Always on settings; there is no tick polling or periodic entity scan. New native placements do not create that extra entity or save-state record.

The `experiment/native-lamp-small` branch contains the all-tier implementation and its regression coverage. It remains isolated from `main`; no Mod Portal release is made until the expanded implementation has passed in-game validation.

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

These measurements cover the earlier anchor/helper implementation through v0.1.14. The all-tier native-lamp experiment has not yet been benchmarked, so no FPS or UPS improvement is claimed for it.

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
