# pyLights

[![Factorio Tests](https://github.com/gbjnewman/pyLights/actions/workflows/test.yml/badge.svg)](https://github.com/gbjnewman/pyLights/actions/workflows/test.yml)
[![Pyanodon integration](https://github.com/gbjnewman/pyLights/actions/workflows/py-integration.yml/badge.svg)](https://github.com/gbjnewman/pyLights/actions/workflows/py-integration.yml)

Directional floodlights for Factorio 2.1, designed for large factories and ribbon worlds.

| Floodlight | Footprint | Power while illuminated |
| --- | ---: | ---: |
| Small | 1×1 | 5 kW |
| Medium | 2×2 | 20 kW |
| Large | 3×3 | 45 kW |
| Huge | 4×4 | 110 kW |

- Research the four Floodlighting technologies to unlock each size independently of electric energy distribution.
- Rotate floodlights before or after placement with Factorio's normal Rotate and Reverse Rotate controls.
- Floodlights switch off automatically in daylight. Open a placed floodlight's settings with your normal Open GUI control and enable **Always on** to keep it illuminated.
- Extended light rendering distance keeps long beams visible when the lamp is off-screen. Disable it in startup mod settings if it affects FPS, then restart Factorio.

Works with standalone Factorio, standard Pyanodon and Pyanodon Hard Mode. When the full Pyanodon modpack is installed, floodlight recipes and research use its progression. Actual space-platform placement and removal have not been verified.

## Installation

Install from the [Factorio Mod Portal](https://mods.factorio.com/mod/pylights), or place the release ZIP in your Factorio mods directory without extracting it.

## Development

- [Development and performance tests](docs/development.md)
- [Release and Mod Portal workflows](docs/releases.md)
- [Deferred work](TODO.md)

## License

[MIT](LICENSE)
