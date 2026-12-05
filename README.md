# pyLights

[![Factorio Tests](https://github.com/gbjnewman/pyLights/actions/workflows/test.yml/badge.svg)](https://github.com/gbjnewman/pyLights/actions/workflows/test.yml)
[![Pyanodon integration](https://github.com/gbjnewman/pyLights/actions/workflows/py-integration.yml/badge.svg)](https://github.com/gbjnewman/pyLights/actions/workflows/py-integration.yml)

Directional electric floodlights for Factorio 2.1, built for large factories and ribbon worlds.

| Floodlight | Footprint | Power while illuminated |
| --- | ---: | ---: |
| Small | 1×1 | 5 kW |
| Medium | 2×2 | 20 kW |
| Large | 3×3 | 45 kW |
| Huge | 4×4 | 110 kW |

Each size has its own Floodlighting technology, separate from electric energy distribution. All four sizes can face north, east, south or west.

## Using floodlights

- Rotate before or after placement with Factorio's normal Rotate and Reverse Rotate controls.
- Open a placed floodlight's settings with your normal Open GUI control. Enable **Always on** to keep it illuminated during daylight.
- Floodlights otherwise switch off automatically when there is enough daylight.
- **Extended light rendering distance** keeps long beams visible when the lamp is off-screen. It is enabled by default; if it affects performance, disable it in startup mod settings and restart Factorio.

Power figures are the demand while the lamp is illuminated.

## Compatibility

Works with standalone Factorio 2.1, Pyanodon and Pyanodon Hard Mode. Space-platform placement and removal have not been verified.

## Installation

Install from the [Factorio Mod Portal](https://mods.factorio.com/mod/pylights), or place the release ZIP in your Factorio mods directory without extracting it.

## Development

- [Development and performance tests](docs/development.md)
- [Release and Mod Portal workflows](docs/releases.md)
- [Open issues and deferred work](TODO.md)

## License

[MIT](LICENSE)
