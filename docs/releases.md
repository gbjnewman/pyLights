# Releases and Mod Portal information

## GitHub Actions secrets

Store API keys as repository Actions secrets; never commit them.

| Secret | Factorio API permission |
| --- | --- |
| `FACTORIO_MOD_PORTAL_UPLOAD_API_KEY` | ModPortal: Upload Mods |
| `FACTORIO_MOD_PORTAL_EDIT_API_KEY` | ModPortal: Edit Mods |

The previous secret names `FACTORIO_MOD_API_KEY` and `FACTORIO_MOD_EDIT_API_KEY` remain accepted as fallbacks.

## Publish a release

- Merge tested gameplay changes and put player-facing notes (one per line) in [release-notes.txt](../release-notes.txt). Leave `info.json` and the existing changelog at the latest published version.
- Run [Publish Mod Portal Release](https://github.com/gbjnewman/pyLights/actions/workflows/release.yml) on `main`. The default `patch` increments the version automatically; choose `minor` or `major` when needed. An optional notes override replaces the queued notes; if neither exists, release-related commit subjects are used.
- Publishing is enabled by default. Click **Run workflow** to prepare, test and publish in one operation. Uncheck `publish` only when you deliberately want a test-only preview. Keep `update_information` checked to sync the listing after publication.

The workflow checks the existing version and both published archives, generates the candidate version and changelog, packages and verifies all files, and tests the same ZIP in standalone, Py and PyHM. Each configuration also loads a save created with the latest published version, checking researched tiers, placed legacy floodlights, their directional helper entities and default Always on state. The regression suite separately covers the earlier v0.1.14 research migration. The baseline is the previous published version, including when resuming an interrupted release. A preview does not write to the repository or the portal. A publishing run records the candidate's version and changelog, clears the queued notes, tags the commit, and uploads and verifies the tested ZIP on both portals. No manual version edits, changelog edits, ZIP uploads or pull-request merges are required.

## Retry a failed publication

If the release was recorded (version and tag exist) but upload or GitHub release creation failed, rerun the failed publishing workflow with `current`. It uses the recorded tag, never the latest gameplay changes. It must not change the release notes or replace published bytes. New increments are blocked until the recorded release is complete. If an information update alone failed after both archives were published, use the information-only workflow below.

If publication failed before the version and tag were recorded, rerun the original release operation. Never move a published tag or overwrite an existing version.

## Update listing information

The repository files are the source of truth for the listing: edit [description](../portal/description.md), [FAQ](../portal/faq.md) and [metadata](../portal/metadata.json). The title and short summary come from `info.json`. The README and in-game mod description should use the same player-facing wording.

If you edit the listing directly on the Mod Portal, copy those changes back into these repository files before running a sync. The sync sends repository content to the Portal; it does not import Portal edits.

Run [Update Mod Portal information](https://github.com/gbjnewman/pyLights/actions/workflows/portal-info.yml) on `main`; preview first and enable `apply` to update. Optionally specify a PNG or JPEG under `portal/` to add to the gallery. This does not increment the version or upload a ZIP.
