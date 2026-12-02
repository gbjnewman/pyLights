# TODO

## Current release

[v0.1.14](https://mods.factorio.com/mod/pylights) is published. [Release workflow](https://github.com/gbjnewman/pyLights/actions/runs/46821664410) passed standalone, Py and PyHM tests, published the tested ZIP, and synchronized the listing.

## Next release

- [ ] Publish prepared v0.1.15 (dedicated Floodlighting research and localisation fix); standalone, Py, PyHM and save-upgrade validation passed.

## Deferred / follow-up

- [ ] Actual Space Age space-platform placement, mining and helper cleanup; shared callbacks pass headlessly, but client verification is explicitly deferred.
- [ ] Isolate render and gameplay memory overhead of the anchor/helper architecture from the extended search-distance setting if needed.
- [ ] Reassess graphical performance on lower-end GPUs or dense factories if players report problems.
- [ ] Revisit recipe or power balance from gameplay feedback.
