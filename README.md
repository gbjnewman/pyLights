# pyLights

[![Factorio Tests](https://github.com/gbjnewman/pyLights/actions/workflows/test.yml/badge.svg)](https://github.com/gbjnewman/pyLights/actions/workflows/test.yml)
[![Pyanodon integration](https://github.com/gbjnewman/pyLights/actions/workflows/py-integration.yml/badge.svg)](https://github.com/gbjnewman/pyLights/actions/workflows/py-integration.yml)

Directional floodlights for Factorio 2.1, designed for large factories and ribbon worlds.

| Floodlight | Size | Power while on |
| --- | --- | ---: |
| Small | 1×1 | 5 kW |
| Medium | 2×2 | 20 kW |
| Large | 3×3 | 45 kW |
| Huge | 4×4 | 110 kW |

Unlock each size through its own Floodlighting technology, independently of electric energy distribution.

Rotate floodlights normally and enable **Always on** if you need daytime lighting. If FPS suffers, disable **Extended light rendering distance** in startup mod settings and restart Factorio.

Works with standalone Factorio, Pyanodon and Pyanodon Hard Mode. Space-platform compatibility has not been verified.

## Installation

Install from the [Factorio Mod Portal](https://mods.factorio.com/mod/pylights), or place the release ZIP in the Factorio mods directory without extracting it.

To build from source:

```sh
python scripts/package_mod.py
```

## Development

- [Development and performance tests](docs/development.md)
- [Release and Mod Portal workflows](docs/releases.md)
- [TODO](TODO.md)

## License

[MIT](LICENSE)
