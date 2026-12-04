# pyLights placement-preview diagnostic

This is a temporary, separate Factorio 2.1 test mod. It does not modify pyLights' production prototypes or runtime code.

It adds three hidden test items for each floodlight size:

- Electric-energy-interface using `secondary-input` (the exact prototype approach used in the previous PR #20 attempt).
- Electric-energy-interface using `dynamic`.
- A native `lamp` entity using a 1 W electrical demand.

The items reuse pyLights' actual anchor footprint and artwork. The native-lamp variant uses the north-facing artwork because only the electrical placement preview is being tested.

## Install

1. Download this branch of the pyLights repository as a ZIP.
2. Extract `tests/placement-preview-mod`.
3. Copy that folder into Factorio's mods directory and rename it to `pylights-placement-preview-test_0.1.0`.
4. Ensure both `pyLights` and `pyLights Placement Preview Test` are enabled.
5. Start a test save with electric poles.

## Give yourself the test items

Open the Factorio console and run these commands individually:

```lua
/c game.player.insert{name="pylights-preview-interface-secondary-small-item", count=1}
/c game.player.insert{name="pylights-preview-interface-dynamic-small-item", count=1}
/c game.player.insert{name="pylights-preview-lamp-small-item", count=1}
```

The same suffixes are available for `medium`, `large`, and `huge`.

## Test

First, hold a vanilla small electric pole or vanilla small lamp and confirm the normal blue supply-area overlay is visible. This is the control.

Then hold each pyLights preview-test item in turn and move the cursor near an existing electric pole.

Record whether the blue pole supply-area overlay appears for each:

| Test item | Result |
|---|---|
| Interface / secondary-input | |
| Interface / dynamic | |
| Native lamp | |

Do not place these test entities unless necessary. If you do place one, mine it before disabling or removing this test mod. The test entities each consume 1 W while placed.

## Interpretation

- If either interface variant displays the overlay, that identifies a viable interface prototype configuration to test in the actual floodlights.
- If only the native lamp variant displays it, the game is treating the native lamp as the suitable placement-preview consumer; the production anchor architecture needs a different design.
- If neither displays it but the vanilla control does, the problem is not simply the entity energy-source type. We should investigate item/ghost placement behaviour and a different engine-supported approach.

These tests require the full Factorio client. Headless prototype loading cannot confirm the visual overlay.
