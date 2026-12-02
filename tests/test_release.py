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
import mod_portal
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
        (self.root / "example").write_text("change")
        self.git("add", "example")
        self.git("commit", "-m", "Add a new feature")
        self.assertEqual(prepare_release.prepare(self.root, "minor", "", "2026-12-02"), "0.2.0")
        self.assertIn("    - Add a new feature\n", self.log.read_text())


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


if __name__ == "__main__":
    unittest.main()
