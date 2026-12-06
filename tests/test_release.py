"""Tests for tools/release.py: python -m unittest discover -s tests -p "test_*.py" """
import hashlib
import json
import os
import shutil
import stat
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import release  # noqa: E402


def make_mod(root, version="1.2.3", extra=None):
    mod = Path(root) / "mod"
    (mod / "sub").mkdir(parents=True)
    manifest = {
        "app": "wonderdraft",
        "id": "some-mod",
        "name": "Some Mod",
        "version": version,
        "entry": "main.gd",
        "supported_wonderdraft": ["1.1.8.2"],
        "repo": "someone/some-mod",
    }
    manifest.update(extra or {})
    (mod / "mod.json").write_text(json.dumps(manifest), encoding="utf-8")
    (mod / "main.gd").write_text("extends Node\n", encoding="utf-8")
    (mod / "sub" / "x.gd").write_text("extends Reference\n", encoding="utf-8")
    return mod, manifest


class ReleaseTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.out = Path(self.tmp) / "dist"

    def tearDown(self):
        # git marks its objects read-only; Windows won't delete those.
        def clear(func, path, _):
            os.chmod(path, stat.S_IWRITE)
            func(path)
        shutil.rmtree(self.tmp, onerror=clear)

    def test_zip_holds_the_mod_under_its_id(self):
        mod, _ = make_mod(self.tmp)
        zip_path, _ = release.build(mod, self.out)
        self.assertEqual(zip_path.name, "some-mod-1.2.3.zip")
        with zipfile.ZipFile(zip_path) as z:
            self.assertEqual(sorted(z.namelist()),
                             ["some-mod/main.gd", "some-mod/mod.json", "some-mod/sub/x.gd"])

    def test_release_manifest_adds_download_and_sha256(self):
        mod, manifest = make_mod(self.tmp)
        zip_path, manifest_path = release.build(mod, self.out)
        self.assertEqual(manifest_path.name, "mod.json")
        got = json.loads(manifest_path.read_text(encoding="utf-8"))
        want = dict(manifest)
        want["download"] = "https://github.com/someone/some-mod/releases/download/1.2.3/some-mod-1.2.3.zip"
        want["sha256"] = hashlib.sha256(zip_path.read_bytes()).hexdigest()
        self.assertEqual(got, want)

    def test_zip_mod_json_is_the_mod_json(self):
        mod, manifest = make_mod(self.tmp)
        zip_path, _ = release.build(mod, self.out)
        with zipfile.ZipFile(zip_path) as z:
            self.assertEqual(json.loads(z.read("some-mod/mod.json")), manifest)

    def test_same_files_give_the_same_zip(self):
        mod, _ = make_mod(self.tmp)
        first = release.build(mod, self.out)[0].read_bytes()
        (mod / "main.gd").touch()
        second = release.build(mod, self.out)[0].read_bytes()
        self.assertEqual(first, second)

    def test_skips_dot_folders_and_caches(self):
        mod, _ = make_mod(self.tmp)
        (mod / ".import").mkdir()
        (mod / ".import" / "icon.stex").write_bytes(b"x")
        (mod / "__pycache__").mkdir()
        (mod / "__pycache__" / "a.pyc").write_bytes(b"x")
        zip_path, _ = release.build(mod, self.out)
        with zipfile.ZipFile(zip_path) as z:
            self.assertFalse([n for n in z.namelist() if ".import" in n or "__pycache__" in n])

    def test_refuses_a_version_that_is_not_x_y_z(self):
        mod, _ = make_mod(self.tmp, version="0.1")
        with self.assertRaises(release.ReleaseError):
            release.build(mod, self.out)

    def test_refuses_a_mod_without_repo(self):
        mod, _ = make_mod(self.tmp, extra={"repo": None})
        with self.assertRaises(release.ReleaseError):
            release.build(mod, self.out)

    def test_refuses_a_bad_id(self):
        mod, _ = make_mod(self.tmp, extra={"id": "Bad Id"})
        with self.assertRaises(release.ReleaseError):
            release.build(mod, self.out)

    def _git_mod(self):
        mod, _ = make_mod(self.tmp)
        root = Path(self.tmp)
        for args in (["init", "-q"], ["add", "-A"],
                     ["-c", "user.name=t", "-c", "user.email=t@example.com",
                      "-c", "commit.gpgsign=false", "-c", "core.hooksPath=",
                      "commit", "-q", "-m", "x"]):
            subprocess.run(["git", *args], cwd=root, check=True, capture_output=True)
        return root, mod

    def test_only_committed_files_ship(self):
        root, mod = self._git_mod()
        (mod / "notes.txt").write_text("stray", encoding="utf-8")
        zip_path, _ = release.build(mod, self.out, files=release.tracked_files(root, mod))
        with zipfile.ZipFile(zip_path) as z:
            self.assertNotIn("some-mod/notes.txt", z.namelist())
            self.assertIn("some-mod/main.gd", z.namelist())

    def test_uncommitted_changes_are_refused(self):
        root, mod = self._git_mod()
        self.assertEqual(release.uncommitted(root, mod), "")
        (mod / "main.gd").write_text("extends Node2D", encoding="utf-8")
        self.assertNotEqual(release.uncommitted(root, mod), "")

    def test_the_real_mod_builds(self):
        zip_path, manifest_path = release.build(ROOT / "mod", self.out)
        with zipfile.ZipFile(zip_path) as z:
            names = z.namelist()
        self.assertIn("uvtt-export/mod.json", names)
        self.assertIn("uvtt-export/icon.png", names)
        self.assertTrue(all(n.startswith("uvtt-export/") for n in names))
        self.assertFalse([n for n in names if not n.endswith((".gd", ".json", ".png"))])


if __name__ == "__main__":
    unittest.main()
