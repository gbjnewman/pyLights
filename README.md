# pyLights

Directional floodlights for Factorio 2.1.

## Current status

Initial development version. The first implementation is intended to provide one placeable, electrically powered directional floodlight.

## Design

The floodlight uses Factorio's native oriented light definition. The implementation deliberately avoids runtime tick handlers, entity scans, and per-tick rendering updates. Direction and lighting are handled by the game engine.

This keeps the Lua runtime cost independent of the number of floodlights placed.

## Initial behaviour

- Configured for four-way rotation with the normal rotate key; actual rotation and beam alignment still need in-game confirmation.
- Large white light cone.
- Electric power consumption (20 kW continuously while connected).
- Unlocked with electric energy distribution 1.
- Factorio 2.1.

The first pass reuses a vanilla lamp sprite as placeholder artwork. Graphics, light range, intensity, power draw, and technology placement will be tuned after an in-game test. The light is configured to render only above a minimum darkness threshold, but the electric interface currently draws power continuously.

## Compatibility

The mod depends only on Factorio 2.1 base. It does not depend on Pyanodon's mods and does not alter their prototypes beyond adding its recipe unlock to the existing electric energy distribution technology when available.

## Performance

There is no `control.lua` and no per-tick Lua work. Each floodlight is one native electric-energy-interface entity with one native oriented light.
