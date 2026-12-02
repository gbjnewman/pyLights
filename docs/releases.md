# Release and Mod Portal workflows

## GitHub Actions secrets

Create keys in your [Factorio profile](https://factorio.com/profile) and store them as repository Actions secrets. Never commit API keys.

| Secret | Factorio API permission |
| --- | --- |
| `FACTORIO_MOD_API_KEY` | ModPortal: Upload Mods |
| `FACTORIO_MOD_EDIT_API_KEY` | ModPortal: Edit Mods |
| `FACTORIO_MOD_PUBLISH_API_KEY` | ModPortal: Publish Mods (first publication only) |

## Release a version

Open [Release pyLights](https://github.com/gbjnewman/pyLights/actions/workflows/release.yml) and run it on `main`.

- Choose `current` for initial publication or a retry; `patch`, `minor` or `major` for a new version.
- For a new version, changelog notes default to commit subjects since the previous version tag (or the last change to `info.json` if there is no tag). Enter explicit notes, one per line, to override.
- Leave `publish` unchecked for a build/test preview. Enable it to publish.
- Enable `create_on_portal` only for a new listing; enable `update_information` to sync the listing after publishing.

Standalone, Py and PyHM must pass using the same candidate ZIP before publication. An unavailable pinned source blocks release. The workflow records the version and changelog, tags the commit, uploads and verifies the archive on Factorio, then creates the GitHub release.

If a publication step fails after the version/tag is recorded, retry with `current` before merging further changes. An identical portal archive is skipped; a different archive for an existing version is rejected. A manually published version with different ZIP bytes must be followed by a new version rather than overwritten.

## Update listing information

Edit [portal description](../portal/description.md), [FAQ](../portal/faq.md) and [metadata](../portal/metadata.json). The title and summary come from `info.json`.

Run [Update Mod Portal information](https://github.com/gbjnewman/pyLights/actions/workflows/portal-info.yml) on `main`, first in preview mode and then with `apply` enabled. Optionally specify a PNG or JPEG under `portal/` to add to the gallery.

This does not increment the version or upload a new ZIP. Changelog updates belong to the release workflow.
