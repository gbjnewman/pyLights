"""Offline release and portal API contract tests; never publish or use real keys."""

import contextlib
import hashlib
import io
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import github_release
import check_save_upgrade
import mod_portal
import package_mod
import prepare_release


class ReleaseTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.info = self.root / "info.json"
        self.log = self.root / "changelog.txt"
        self.info.write_text('{"name":"pylights","version":"0.1.14"}\n')
        self.log.write_text("-" * 99 + "\nVersion: 0.1.14\n  Changes:\n    - Initial\n")

    def git(self, *args):
        subprocess.run(["git", *args], cwd=self.root, check=True, capture_output=True)

    def test_increments(self):
        for kind, expected in (("current", "0.1.14"), ("patch", "0.1.15"), ("minor", "0.2.0"), ("major", "1.0.0")):
            self.assertEqual(prepare_release.next_version("0.1.14", kind), expected)
        with self.assertRaises(ValueError):
            prepare_release.next_version("1.0.65535", "patch")

    def test_current_does_not_change_files(self):
        old = self.info.read_bytes(), self.log.read_bytes()
        self.assertEqual(prepare_release.prepare(self.root, "current", "", "2026-12-02"), "0.1.14")
        self.assertEqual((self.info.read_bytes(), self.log.read_bytes()), old)
        with self.assertRaises(ValueError):
            prepare_release.prepare(self.root, "current", "Alter history", "2026-12-02")

    def test_bump_with_explicit_notes(self):
        previous = self.log.read_text()
        version = prepare_release.prepare(self.root, "patch", "- Fix a beam\nFix a beam\nUpdate artwork", "2026-12-02")
        self.assertEqual(version, "0.1.15")
        self.assertEqual(json.loads(self.info.read_text())["version"], version)
        self.assertEqual(self.log.read_text().splitlines()[:7], [
            "-" * 99, "Version: 0.1.15", "Date: 2026-12-02", "", "  Changes:",
            "    - Fix a beam", "    - Update artwork",
        ])
        self.assertTrue(self.log.read_text().endswith(previous))

    def test_changelog_from_git(self):
        self.git("init", "-b", "main")
        self.git("config", "user.name", "Test")
        self.git("config", "user.email", "test@example.invalid")
        self.git("add", ".")
        self.git("commit", "-m", "First release")
        self.git("tag", "v0.1.14")
        (self.root / "README.md").write_text("Documentation only")
        self.git("add", "README.md")
        self.git("commit", "-m", "Internal documentation update")
        (self.root / "control.lua").write_text("change")
        self.git("add", "control.lua")
        self.git("commit", "-m", "Add a new feature")
        self.assertEqual(prepare_release.prepare(self.root, "minor", "", "2026-12-02"), "0.2.0")
        self.assertIn("    - Add a new feature\n", self.log.read_text())
        self.assertNotIn("Internal documentation update", self.log.read_text())

    def test_prepared_notes_used_without_manual_input(self):
        notes = self.root / "release-notes.txt"
        notes.write_text("A player-facing change\n")
        prepare_release.prepare(self.root, "patch", "", "2026-12-02")
        self.assertIn("    - A player-facing change\n", self.log.read_text())
        self.assertEqual(notes.read_text(), "A player-facing change\n")

    def test_explicit_notes_override_pending_notes(self):
        (self.root / "release-notes.txt").write_text("Pending notes\n")
        prepare_release.prepare(self.root, "patch", "Explicit notes", "2026-12-02")
        self.assertIn("Explicit notes", self.log.read_text())
        self.assertNotIn("Pending notes", self.log.read_text())


class PortalTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.archive = Path(self.temp.name) / "pylights_0.1.14.zip"
        with ZipFile(self.archive, "w") as z:
            z.writestr("pylights_0.1.14/info.json", '{"name":"pylights","version":"0.1.14"}')
            z.writestr("pylights_0.1.14/changelog.txt", "-" * 99 + "\nVersion: 0.1.14\n")
        self.sha = hashlib.sha1(self.archive.read_bytes()).hexdigest()
        self.keys = {
            "FACTORIO_MOD_API_KEY": "fake-upload",
            "FACTORIO_MOD_PUBLISH_API_KEY": "fake-publish",
            "FACTORIO_MOD_EDIT_API_KEY": "fake-edit",
        }

    def test_multipart_repeated_tags_and_file(self):
        body, kind = mod_portal.multipart([("tags", "power"), ("tags", "environment")], ("file", self.archive, "application/zip"))
        self.assertEqual(body.count(b'name="tags"'), 2)
        self.assertIn(self.archive.read_bytes(), body)
        self.assertIn("multipart/form-data; boundary=", kind)

    def test_missing_listing_requires_initial_permission(self):
        with patch.object(mod_portal, "listing", return_value=None), patch.dict(os.environ, {}, clear=True):
            with self.assertRaisesRegex(mod_portal.PortalError, "listing not found"):
                mod_portal.release_status(self.archive, False)
            with self.assertRaisesRegex(mod_portal.PortalError, "PUBLISH_API_KEY"):
                mod_portal.release_status(self.archive, True)

    def test_duplicate_exact_archive_is_safe(self):
        with patch.object(mod_portal, "listing", return_value={"releases": [{"version": "0.1.14", "sha1": self.sha}]}):
            with contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(mod_portal.release_status(self.archive, False)[0], "existing")
        with patch.object(mod_portal, "listing", return_value={"releases": [{"version": "0.1.14", "sha1": "different"}]}):
            with self.assertRaisesRegex(mod_portal.PortalError, "different ZIP bytes"):
                mod_portal.release_status(self.archive, False)

    def test_public_preflight_without_key(self):
        with patch.object(mod_portal, "listing", return_value={"releases": [{"version": "0.1.13"}]}), patch.dict(os.environ, {}, clear=True):
            self.assertEqual(mod_portal.release_status(self.archive, False, require_key=False)[0], "upload")
            with self.assertRaisesRegex(mod_portal.PortalError, "API_KEY"):
                mod_portal.release_status(self.archive, False)

    def test_stale_release_is_rejected_even_if_identical(self):
        with patch.object(mod_portal, "listing", return_value={"releases": [
            {"version": "0.1.14", "sha1": self.sha}, {"version": "0.1.15", "sha1": "newer"},
        ]}):
            with self.assertRaisesRegex(mod_portal.PortalError, "newer release"):
                mod_portal.release_status(self.archive, False, require_key=False)

    def test_pending_version_blocks_increment(self):
        with patch.object(mod_portal, "listing", return_value={"releases": [{"version": "0.1.14"}]}):
            self.assertEqual(mod_portal.check_base("0.1.14"), "0.1.14")
            with self.assertRaisesRegex(mod_portal.PortalError, "unfinished release"):
                mod_portal.check_base("0.1.15")

    def test_listing_uses_a_fresh_url_each_time(self):
        with patch.object(mod_portal.time, "time_ns", side_effect=[101, 102]), patch.object(mod_portal, "request_json", return_value={}) as api:
            mod_portal.listing("pylights")
            mod_portal.listing("pylights")
        self.assertEqual(api.call_args_list[0].args[0], mod_portal.PORTAL + "/api/mods/pylights?_pylights_release_check=101")
        self.assertEqual(api.call_args_list[1].args[0], mod_portal.PORTAL + "/api/mods/pylights?_pylights_release_check=102")
        self.assertTrue(all(call.kwargs == {"allow_missing": True} for call in api.call_args_list))

    def test_upload_waits_for_listing_and_rejects_wrong_hash(self):
        old = {"releases": [{"version": "0.1.13", "sha1": "old"}]}
        for digest in (self.sha, "wrong"):
            new = {"releases": [{"version": "0.1.14", "sha1": digest}]}
            with patch.dict(os.environ, self.keys, clear=True), patch.object(mod_portal, "listing", side_effect=[old, old, new]), patch.object(mod_portal, "request_json", side_effect=[{"upload_url": "https://mods.factorio.com/signed"}, {"success": True}]), patch.object(mod_portal.time, "sleep") as sleep, contextlib.redirect_stdout(io.StringIO()):
                if digest == self.sha:
                    mod_portal.publish(self.archive, False)
                else:
                    with self.assertRaisesRegex(mod_portal.PortalError, "different ZIP bytes"):
                        mod_portal.publish(self.archive, False)
                sleep.assert_called_once_with(1)

    def test_publish_existing_mod(self):
        remote_before = {"releases": [{"version": "0.1.13", "sha1": "old"}]}
        remote_after = {"releases": [{"version": "0.1.14", "sha1": self.sha}]}
        with patch.dict(os.environ, self.keys, clear=True), patch.object(mod_portal, "listing", side_effect=[remote_before, remote_after]), patch.object(mod_portal, "request_json", side_effect=[{"upload_url": "https://mods.factorio.com/signed"}, {"success": True}]) as api, contextlib.redirect_stdout(io.StringIO()):
            mod_portal.publish(self.archive, False)
        self.assertEqual(api.call_args_list[0].args[0], mod_portal.PORTAL + "/api/v2/mods/releases/init_upload")
        self.assertEqual(api.call_args_list[0].kwargs["key"], "fake-upload")
        self.assertNotIn("key", api.call_args_list[1].kwargs)
        self.assertEqual(api.call_args_list[1].kwargs["file"][1], self.archive)

    def test_first_publish(self):
        remote = {"releases": [{"version": "0.1.14", "sha1": self.sha}]}
        with patch.dict(os.environ, self.keys, clear=True), patch.object(mod_portal, "listing", side_effect=[None, remote]), patch.object(mod_portal, "request_json", side_effect=[{"upload_url": "https://mods.factorio.com/signed"}, {"success": True}]) as api, contextlib.redirect_stdout(io.StringIO()):
            mod_portal.publish(self.archive, True)
        self.assertTrue(api.call_args_list[0].args[0].endswith("/mods/init_publish"))
        self.assertEqual(api.call_args_list[0].kwargs["key"], "fake-publish")
        self.assertIn(("license", "default_mit"), api.call_args_list[1].kwargs["fields"])

    def test_information_preview_and_update(self):
        with patch.object(mod_portal, "request_json", return_value={"success": True}) as api, contextlib.redirect_stdout(io.StringIO()):
            mod_portal.update_details(False)
            api.assert_not_called()
            with patch.dict(os.environ, self.keys, clear=True):
                mod_portal.update_details(True)
            self.assertTrue(api.call_args.args[0].endswith("/mods/edit_details"))
            self.assertEqual(api.call_args.kwargs["key"], "fake-edit")
            self.assertIn(("license", "default_mit"), api.call_args.kwargs["fields"])
            self.assertIn(("tags", "power"), api.call_args.kwargs["fields"])

    def test_unsafe_url_rejected(self):
        with self.assertRaises(mod_portal.PortalError):
            mod_portal.upload_url({"upload_url": "http://example.invalid/upload"})
        with self.assertRaises(mod_portal.PortalError):
            mod_portal.request_json("https://example.invalid/other", key="fake-secret")


class SaveUpgradeTests(unittest.TestCase):
    def test_baseline_metadata_uses_the_requested_published_release(self):
        digest = "a" * 64
        payload = {
            "tag_name": "v0.1.15",
            "draft": False,
            "assets": [{
                "name": "pylights_0.1.15.zip",
                "digest": "sha256:" + digest,
            }],
        }
        response = io.BytesIO(json.dumps(payload).encode())
        with patch.object(check_save_upgrade, "urlopen", return_value=response) as api:
            result = check_save_upgrade.published_baseline("0.1.15")
        self.assertEqual(result, (
            "pylights_0.1.15.zip",
            digest,
            "https://github.com/gbjnewman/pyLights/releases/download/v0.1.15/pylights_0.1.15.zip",
        ))
        self.assertEqual(
            api.call_args.args[0].full_url,
            "https://api.github.com/repos/gbjnewman/pyLights/releases/tags/v0.1.15",
        )

    def test_baseline_metadata_rejects_unverifiable_release_assets(self):
        response = io.BytesIO(json.dumps({
            "tag_name": "v0.1.15",
            "draft": False,
            "assets": [{"name": "pylights_0.1.15.zip"}],
        }).encode())
        with patch.object(check_save_upgrade, "urlopen", return_value=response):
            with self.assertRaisesRegex(RuntimeError, "SHA-256 digest"):
                check_save_upgrade.published_baseline("0.1.15")


class WorkflowTests(unittest.TestCase):
    def test_portal_information_workflow_accepts_documented_and_legacy_edit_keys(self):
        root = Path(__file__).resolve().parents[1]
        workflow = (root / ".github/workflows/portal-info.yml").read_text()
        self.assertIn(
            "secrets.FACTORIO_MOD_PORTAL_EDIT_API_KEY || secrets.FACTORIO_MOD_EDIT_API_KEY",
            workflow,
        )

    def test_pyanodon_workflow_runs_when_save_upgrade_scenario_changes(self):
        root = Path(__file__).resolve().parents[1]
        workflow = (root / ".github/workflows/py-integration.yml").read_text()
        self.assertIn('      - "tests/upgrade-scenario/**"', workflow)
        self.assertIn('      - "scripts/check_save_upgrade.py"', workflow)

    def test_release_workflow_passes_the_previous_version_to_both_checks(self):
        root = Path(__file__).resolve().parents[1]
        workflow = (root / ".github/workflows/release.yml").read_text()
        self.assertIn('git show "$source^:info.json"', workflow)
        self.assertEqual(
            workflow.count("baseline_version: ${{ needs.prepare.outputs.baseline_version }}"),
            2,
        )
        for path in (".github/workflows/test.yml", ".github/workflows/py-integration.yml"):
            candidate_workflow = (root / path).read_text()
            self.assertIn('--baseline-version "$BASELINE_VERSION"', candidate_workflow)


class PackageTests(unittest.TestCase):
    def test_complete_archive_and_missing_or_modified_asset(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            files = [
                "thumbnail.png", "LICENSE", "control.lua", "data.lua", "data-final-fixes.lua",
                "settings.lua", "tests/lighting.lua", "prototypes/light.lua", "locale/en/locale.cfg",
                "graphics/light.png", "migrations/0.1.15.lua",
            ]
            for name in files:
                path = root / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(name.encode())
            (root / "info.json").write_text('{"name":"pylights","version":"0.1.15"}')
            (root / "changelog.txt").write_text("-" * 99 + "\nVersion: 0.1.15\n")
            (root / "release-notes.txt").write_text("Pending notes")
            with contextlib.redirect_stdout(io.StringIO()):
                archive = package_mod.build(root)
            with ZipFile(archive) as z:
                entries = {name: z.read(name) for name in z.namelist()}
            self.assertIn("pylights_0.1.15/migrations/0.1.15.lua", entries)
            self.assertNotIn("pylights_0.1.15/release-notes.txt", entries)
            (root / "README.md").write_text("Unrelated documentation")
            with contextlib.redirect_stdout(io.StringIO()):
                package_mod.verify(root, archive)
            graphic = "pylights_0.1.15/graphics/light.png"
            for missing in (True, False):
                modified = entries.copy()
                if missing:
                    del modified[graphic]
                else:
                    modified[graphic] = b"wrong image"
                with ZipFile(archive, "w") as z:
                    for name, content in modified.items():
                        z.writestr(name, content)
                with self.assertRaises(AssertionError):
                    package_mod.verify(root, archive)


class GitHubReleaseTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.archive = Path(temporary.name) / "pylights_0.1.15.zip"
        self.archive.write_bytes(b"exact tested archive")
        self.release = {"assets": [{
            "name": self.archive.name,
            "digest": "sha256:" + hashlib.sha256(self.archive.read_bytes()).hexdigest(),
        }]}

    def test_verify_digest_not_filename(self):
        self.assertEqual(github_release.asset_status(self.archive, None), "missing")
        self.assertEqual(github_release.asset_status(self.archive, {"assets": []}), "missing")
        self.assertEqual(github_release.asset_status(self.archive, self.release), "existing")
        self.release["assets"][0]["digest"] = "sha256:wrong"
        with self.assertRaisesRegex(ValueError, "different or unverifiable"):
            github_release.asset_status(self.archive, self.release)

    def test_existing_verified_release_is_not_republished(self):
        with patch.object(github_release, "read_release", return_value=self.release), patch.object(github_release.subprocess, "run") as command, contextlib.redirect_stdout(io.StringIO()):
            github_release.publish("owner/repo", "v0.1.15", self.archive)
            command.assert_not_called()

    def test_missing_asset_can_be_resumed(self):
        with patch.object(github_release, "read_release", side_effect=[{"assets": []}, self.release]), patch.object(github_release.subprocess, "run") as command, contextlib.redirect_stdout(io.StringIO()):
            github_release.publish("owner/repo", "v0.1.15", self.archive)
            self.assertEqual(command.call_args.args[0][:4], ["gh", "release", "upload", "v0.1.15"])

    def test_api_failure_is_not_treated_as_missing(self):
        with patch.object(github_release.subprocess, "run", return_value=subprocess.CompletedProcess([], 1, "", "gh: Not Found (HTTP 404)")):
            self.assertIsNone(github_release.read_release("owner/repo", "v0.1.15"))
        with patch.object(github_release.subprocess, "run", return_value=subprocess.CompletedProcess([], 1, "", "gh: Bad Gateway (HTTP 502)")):
            with self.assertRaises(RuntimeError):
                github_release.read_release("owner/repo", "v0.1.15")


if __name__ == "__main__":
    unittest.main()
