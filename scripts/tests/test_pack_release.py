from __future__ import annotations

import json
import os
import shutil
import tempfile
import unittest
import zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FIXTURE = os.path.join(os.path.dirname(__file__), "fixtures", "mini")

import sys

sys.path.insert(0, os.path.join(ROOT, "scripts"))
import pack_release  # noqa: E402


class ValidateTreeTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        shutil.copytree(FIXTURE, os.path.join(self.tmp, "mini"))
        self.mini = os.path.join(self.tmp, "mini")

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def test_valid_fixture_lists_glb_catalog_audio(self):
        files = pack_release.validate_tree(self.mini)
        paths = [f["path"] for f in files]
        self.assertEqual(
            paths,
            [
                "assets/runtime/hero.glb",
                "audio/burung.mp3",
                "audio/musik.mp3",
                "catalog.json",
            ],
        )

    def test_hash_mismatch_raises(self):
        catalog_path = os.path.join(self.mini, "catalog.json")
        with open(catalog_path, encoding="utf-8") as fh:
            catalog = json.load(fh)
        catalog[0]["sha256"] = "0" * 64
        with open(catalog_path, "w", encoding="utf-8") as fh:
            json.dump(catalog, fh)
        with self.assertRaises(pack_release.PackError):
            pack_release.validate_tree(self.mini)

    def test_missing_audio_raises(self):
        os.remove(os.path.join(self.mini, "dev/game/assets/runtime/musik.mp3"))
        with self.assertRaises(pack_release.PackError):
            pack_release.validate_tree(self.mini)

    def test_bad_magic_raises(self):
        glb = os.path.join(self.mini, "assets/runtime/hero.glb")
        with open(glb, "wb") as fh:
            fh.write(b"XXXX-not-gltf")
        catalog_path = os.path.join(self.mini, "catalog.json")
        digest = pack_release.sha256_file(glb)
        size = os.path.getsize(glb)
        with open(catalog_path, encoding="utf-8") as fh:
            catalog = json.load(fh)
        catalog[0]["sha256"] = digest
        catalog[0]["bytes"] = size
        with open(catalog_path, "w", encoding="utf-8") as fh:
            json.dump(catalog, fh)
        with self.assertRaises(pack_release.PackError):
            pack_release.validate_tree(self.mini)


class WritePackTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        shutil.copytree(FIXTURE, os.path.join(self.tmp, "mini"))
        self.mini = os.path.join(self.tmp, "mini")
        self.out = os.path.join(self.tmp, "out")

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def test_pack_is_deterministic_and_named(self):
        m1 = pack_release.write_pack(self.mini, self.out, 1, "1.3.7")
        sha1 = m1["pack"]["sha256"]
        shutil.rmtree(self.out)
        m2 = pack_release.write_pack(self.mini, self.out, 1, "1.3.7")
        self.assertEqual(sha1, m2["pack"]["sha256"])
        self.assertEqual(m1["pack"]["file"], "asset-3d.zip")
        self.assertEqual(m1["file_count"], 4)
        self.assertTrue(os.path.isfile(os.path.join(self.out, "asset-3d.zip")))
        with open(os.path.join(self.out, "SHA256SUMS"), encoding="utf-8") as fh:
            sums = fh.read()
        self.assertEqual(sums, sha1 + "  asset-3d.zip\n")

    def test_zip_contains_expected_members(self):
        pack_release.write_pack(self.mini, self.out, 1, "1.3.7")
        with zipfile.ZipFile(os.path.join(self.out, "asset-3d.zip")) as zf:
            names = sorted(zf.namelist())
        self.assertEqual(
            names,
            [
                "assets/runtime/hero.glb",
                "audio/burung.mp3",
                "audio/musik.mp3",
                "catalog.json",
            ],
        )


class ActiveAndCliTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        shutil.copytree(FIXTURE, os.path.join(self.tmp, "mini"))
        self.mini = os.path.join(self.tmp, "mini")
        self.out = os.path.join(self.tmp, "out")

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def test_first_version_is_one(self):
        self.assertEqual(pack_release.next_release_version(self.mini), 1)

    def test_next_version_increments(self):
        os.makedirs(os.path.join(self.mini, "metadata"))
        pack_release.write_json(
            os.path.join(self.mini, "metadata", "active.json"),
            {"release_version": 3},
        )
        self.assertEqual(pack_release.next_release_version(self.mini), 4)

    def test_build_active_urls(self):
        manifest = pack_release.write_pack(self.mini, self.out, 3, "1.3.7")
        active = pack_release.build_active(manifest)
        self.assertEqual(active["release_version"], 3)
        self.assertEqual(
            active["pack"]["url"],
            "https://github.com/sambasku/asset-3d/releases/download/v3/asset-3d.zip",
        )
        self.assertEqual(
            active["manifest_url"],
            "https://github.com/sambasku/asset-3d/releases/download/v3/manifest.json",
        )
        self.assertEqual(active["pack"]["sha256"], manifest["pack"]["sha256"])

    def test_cli_pack_writes_out_and_defaults_to_v1(self):
        code = pack_release.main(
            [
                "--root",
                self.mini,
                "--out",
                self.out,
            ]
        )
        self.assertEqual(code, 0)
        self.assertTrue(os.path.isfile(os.path.join(self.out, "asset-3d.zip")))
        with open(os.path.join(self.out, "active.json"), encoding="utf-8") as fh:
            active = json.load(fh)
        self.assertEqual(active["release_version"], 1)


class PublishTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        shutil.copytree(FIXTURE, os.path.join(self.tmp, "mini"))
        self.mini = os.path.join(self.tmp, "mini")
        self.out = os.path.join(self.tmp, "out")
        os.makedirs(os.path.join(self.mini, "metadata"))
        self.calls = []

        def fake_gh(args):
            self.calls.append(list(args))
            if args[:2] == ["auth", "status"]:
                return "ok"
            if args[:2] == ["release", "view"]:
                raise pack_release.PackError("release not found")
            if args[:2] == ["release", "create"]:
                return "created"
            raise AssertionError(args)

        self.fake_gh = fake_gh

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def test_publish_creates_release_and_writes_pointer(self):
        orig = pack_release.run_gh
        pack_release.run_gh = self.fake_gh
        try:
            code = pack_release.main(
                [
                    "--root",
                    self.mini,
                    "--out",
                    self.out,
                    "--publish",
                ]
            )
        finally:
            pack_release.run_gh = orig
        self.assertEqual(code, 0)
        create = [c for c in self.calls if c[:2] == ["release", "create"]]
        self.assertEqual(len(create), 1)
        self.assertEqual(create[0][2], "v1")
        pointer = os.path.join(self.mini, "metadata", "active.json")
        self.assertTrue(os.path.isfile(pointer))
        with open(pointer, encoding="utf-8") as fh:
            active = json.load(fh)
        self.assertEqual(active["release_version"], 1)

    def test_publish_increments_after_first_release(self):
        orig = pack_release.run_gh
        pack_release.run_gh = self.fake_gh
        try:
            pack_release.main(
                [
                    "--root",
                    self.mini,
                    "--out",
                    self.out,
                    "--publish",
                ]
            )
            musik = os.path.join(self.mini, "dev/game/assets/runtime/musik.mp3")
            with open(musik, "wb") as fh:
                fh.write(b"ID3fixture-musik-v2")
            self.calls.clear()
            code = pack_release.main(
                [
                    "--root",
                    self.mini,
                    "--out",
                    self.out,
                    "--publish",
                ]
            )
        finally:
            pack_release.run_gh = orig
        self.assertEqual(code, 0)
        create = [c for c in self.calls if c[:2] == ["release", "create"]]
        self.assertEqual(len(create), 1)
        self.assertEqual(create[0][2], "v2")

    def test_publish_skips_when_sha_unchanged(self):
        orig = pack_release.run_gh
        pack_release.run_gh = self.fake_gh
        try:
            pack_release.main(
                [
                    "--root",
                    self.mini,
                    "--out",
                    self.out,
                    "--publish",
                ]
            )
            self.calls.clear()
            code = pack_release.main(
                [
                    "--root",
                    self.mini,
                    "--out",
                    self.out,
                    "--publish",
                ]
            )
        finally:
            pack_release.run_gh = orig
        self.assertEqual(code, 0)
        create = [c for c in self.calls if c[:2] == ["release", "create"]]
        self.assertEqual(create, [])


if __name__ == "__main__":
    unittest.main()
