# TODO

## Release checklist

- [x] Four native-rotatable floodlight tiers, matching world sprites and icons, aligned beams, and selection boxes.
- [x] In-game PyHM validation of lighting, rotation, click area, shadows, power loss, Always on, blueprint/robot lifecycle, undo/redo, and save/reload.
- [x] Confirm Huge beam coverage and off-screen visibility; provide an opt-out startup setting and measure graphical performance.
- [x] Verify direct ingredient-producer availability at every unlock in standalone, Py and PyHM.
- [x] Verify Factorio 2.1.25 lifecycle, geometry, recipe and performance tests ([v0.1.14 runs](https://github.com/gbjnewman/pyLights/actions/runs/46814664471), [Py/PyHM](https://github.com/gbjnewman/pyLights/actions/runs/46814664388), [simulation benchmark](https://github.com/gbjnewman/pyLights/actions/runs/46814664361)).
- [x] Keep only the production prototypes and the useful regression/benchmark fixtures; exclude generated benchmark output, Blender source files and development scripts from the release ZIP.
- [x] Provide a versioned release ZIP, portal thumbnail, consistent locale and changelog; validate the packaged mod on a fresh map.
- [x] Select the MIT license and add its LICENSE file to the source and release ZIP.
- [x] Merge the approved implementation into main (PyHM source download returned HTTP 500 in CI; the identical packaged mod passed local PyHM tests).
- [x] Add release automation: version/changelog preparation, tested ZIP, Git tag, Mod Portal upload and GitHub release.
- [x] Add separate information-only workflow and repo-managed listing description, FAQ, metadata and optional gallery upload.
- [x] Configure upload, edit and first-publication API keys (repository owner confirmed; live authentication not yet exercised).
- [x] Restore PyHM CI using Git fetch of the same exact pinned commits; [standalone](https://github.com/gbjnewman/pyLights/actions/runs/46820178221) and [Py/PyHM integration](https://github.com/gbjnewman/pyLights/actions/runs/46820177830) passed.
- [x] Run the combined Release pyLights workflow in build/test-only mode ([successful v0.1.14 dry run](https://github.com/gbjnewman/pyLights/actions/runs/46820842444)).
- [ ] Perform the first live portal publication and information sync.

## Deferred / follow-up

- [ ] Actual Space Age space-platform placement, mining and helper cleanup; shared callbacks pass headlessly, but client verification is explicitly deferred.
- [ ] Isolate render and gameplay memory overhead of the anchor/helper architecture from the extended search-distance setting if needed.
- [ ] Reassess graphical performance on lower-end GPUs or dense factories if players report problems.
- [ ] Revisit recipe or power balance from gameplay feedback.

The [pre-release implementation checklist](https://github.com/gbjnewman/pyLights/blob/ebdcb6733b623dd03cfd29235ac8a36b96c3a355/TODO.md) retains the detailed historical test record. Client confirmations concern the tested versions of the implementation, not a graphical test of the final ZIP. No legacy migration is needed: pyLights has not yet been published.
