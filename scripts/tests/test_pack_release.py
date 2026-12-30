from __future__ import annotations

import contextlib
import hashlib
import io
import json
import os
import runpy
import shutil
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import pack_release  # noqa: E402

GOOD_PACK = b"GDPC\0maps/sambas/map.scn\0maps/sambas/map.json\0"

# Pengganti Godot dan gh: mencatat argumen, lalu meniru hasil sesuai env.
FAKE_TOOL = """#!{python}
import os, sys
args = sys.argv[1:]
with open(os.environ["FAKE_LOG"], "a", encoding="utf-8") as fh:
    fh.write(" ".join(args) + "\\n")
if os.environ.get("FAKE_FAIL", "-") in args:
    sys.exit(1)
if "--export-pack" in args and "FAKE_PACK" in os.environ:
    with open(args[-1], "wb") as fh:
        fh.write(bytes.fromhex(os.environ["FAKE_PACK"]))
"""


class PackReleaseTest(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.root)
        project = self.root / "dev/godot"
        for pack_id in ("sambas", "singkawang"):
            (project / "maps" / pack_id).mkdir(parents=True)
            (project / "maps" / pack_id / "map.json").write_text(
                '{"format": 7}', encoding="utf-8"
            )
        (project / "hero.gd").write_text("extends Node", encoding="utf-8")
        self.out = self.root / "out"
        self.pointer = self.root / "metadata/active.json"
        self.log = self.root / "panggilan.log"

        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        for name in ("godot", "gh"):
            tool = bin_dir / name
            tool.write_text(FAKE_TOOL.format(python=sys.executable), encoding="utf-8")
            tool.chmod(0o755)
        env = mock.patch.dict(
            os.environ,
            {
                "PATH": str(bin_dir) + os.pathsep + os.environ["PATH"],
                "FAKE_LOG": str(self.log),
                "FAKE_PACK": GOOD_PACK.hex(),
            },
        )
        env.start()
        self.addCleanup(env.stop)
        os.environ.pop("GODOT", None)

    def run_cli(self, *extra):
        with contextlib.redirect_stdout(io.StringIO()):
            return pack_release.main(["--root", str(self.root), *extra])

    def assert_rejected(self, reason):
        """Gagal dengan alasan yang benar, dan pointer rilis tidak dibuat."""
        err = io.StringIO()
        with contextlib.redirect_stderr(err):
            self.assertEqual(self.run_cli("--publish"), 1)
        self.assertIn(reason, err.getvalue())
        self.assertFalse(self.pointer.exists())

    def calls(self):
        return self.log.read_text(encoding="utf-8").splitlines()

    def set_pointer(self, payload):
        self.pointer.parent.mkdir()
        self.pointer.write_text(json.dumps(payload), encoding="utf-8")

    def test_builds_pack_and_describes_it(self):
        self.assertEqual(self.run_cli(), 0)
        self.assertEqual((self.out / "maps-sambas.pck").read_bytes(), GOOD_PACK)
        active = json.loads((self.out / "active.json").read_text(encoding="utf-8"))
        self.assertTrue(active.pop("released_at").endswith("Z"))
        self.assertEqual(
            active,
            {
                "release_version": 1,
                "schema_version": 4,
                "maps": {
                    "sambas": {
                        "file": "maps-sambas.pck",
                        "url": "https://github.com/sambasku/asset-3d/releases/download/v1/maps-sambas.pck",
                        "size": len(GOOD_PACK),
                        "sha256": hashlib.sha256(GOOD_PACK).hexdigest(),
                        "format": 7,
                    },
                },
            },
        )

    def test_bakes_then_imports_then_exports(self):
        self.run_cli()
        steps = [line.split("dev/godot ", 1)[1] for line in self.calls()]
        self.assertEqual(steps[0], "--script tools/bake.gd")
        self.assertEqual(steps[1], "--import")
        self.assertTrue(steps[2].startswith("--export-pack maps-sambas "))
        self.assertEqual(len(steps), 3)

    def test_script_without_flags_does_not_publish(self):
        argv = [pack_release.__file__, "--root", str(self.root)]
        with mock.patch.object(sys, "argv", argv):
            with contextlib.redirect_stdout(io.StringIO()):
                with self.assertRaises(SystemExit) as done:
                    runpy.run_path(argv[0], run_name="__main__")
        self.assertEqual(done.exception.code, 0)
        self.assertFalse(self.pointer.exists())
        self.assertFalse(any(c.startswith("release") for c in self.calls()))

    def test_failed_bake_stops_build(self):
        with mock.patch.dict(os.environ, {"FAKE_FAIL": "tools/bake.gd"}):
            self.assert_rejected("tools/bake.gd")
        self.assertEqual(len(self.calls()), 1)

    def test_missing_godot_is_reported(self):
        with mock.patch.dict(os.environ, {"GODOT": "/tidak/ada/godot"}):
            self.assert_rejected("tidak ditemukan: /tidak/ada/godot")

    def test_old_pack_is_not_reused_when_export_writes_nothing(self):
        self.out.mkdir()
        (self.out / "maps-sambas.pck").write_bytes(GOOD_PACK)
        del os.environ["FAKE_PACK"]
        self.assert_rejected("tidak menghasilkan paket")

    def test_pack_without_spawn_map_is_rejected(self):
        os.environ["FAKE_PACK"] = b"GDPC\0maps/sambas/map.json\0".hex()
        self.assert_rejected("maps/sambas/map.scn")

    def test_pack_without_extra_map_is_rejected_when_scene_exists(self):
        (self.root / "dev/godot/maps/sambas/map-geratak-sabo.scn").write_bytes(b"scn")
        self.assert_rejected("maps/sambas/map-geratak-sabo.scn")

    def test_pack_with_extra_map_is_accepted(self):
        extra = b"maps/sambas/map-geratak-sabo.scn\0"
        (self.root / "dev/godot/maps/sambas/map-geratak-sabo.scn").write_bytes(b"scn")
        os.environ["FAKE_PACK"] = (GOOD_PACK + extra).hex()
        self.assertEqual(self.run_cli(), 0)
        self.assertEqual((self.out / "maps-sambas.pck").read_bytes(), GOOD_PACK + extra)

    def test_pack_with_code_or_shader_is_rejected(self):
        for path, name in (
            (b"hero.gdc\0", "hero.gd"),
            (b"shaders/x\0", "shaders/"),
            (b"rumput/angin.gdshader\0", ".gdshader"),
        ):
            with self.subTest(name):
                os.environ["FAKE_PACK"] = (GOOD_PACK + path).hex()
                self.assert_rejected("kode ikut masuk paket: " + name)

    def test_pack_with_another_id_is_rejected(self):
        os.environ["FAKE_PACK"] = (GOOD_PACK + b"maps/singkawang/map.scn\0").hex()
        self.assert_rejected("id lain ikut masuk paket: singkawang")

    def test_unknown_or_unsafe_id_is_rejected(self):
        for pack_id in ("atlantis", "../sambas", "kota-baru"):
            with self.subTest(pack_id):
                with contextlib.redirect_stderr(io.StringIO()) as err:
                    self.assertEqual(self.run_cli("--id", pack_id), 1)
                self.assertIn("id tidak dikenal: " + pack_id, err.getvalue())
                self.assertFalse(self.log.exists())

    def test_legacy_city_flag_still_selects_id(self):
        self.assertEqual(self.run_cli("--city", "sambas"), 0)
        self.assertTrue((self.out / "maps-sambas.pck").is_file())

    def test_releasing_one_id_keeps_the_others(self):
        old = {"url": "https://lama", "sha256": "x"}
        self.set_pointer({"release_version": 3, "maps": {"sambas": old}})
        os.environ["FAKE_PACK"] = GOOD_PACK.replace(b"sambas", b"singkawang").hex()
        self.assertEqual(self.run_cli("--publish", "--id", "singkawang"), 0)
        maps = json.loads(self.pointer.read_text(encoding="utf-8"))["maps"]
        self.assertEqual(maps["sambas"], old)
        self.assertTrue(maps["singkawang"]["url"].endswith("/v4/maps-singkawang.pck"))

    def test_legacy_pointer_cities_are_not_copied(self):
        self.set_pointer({"release_version": 3, "cities": {"sambas": {"url": "https://lama"}}})
        self.assertEqual(self.run_cli(), 0)
        active = json.loads((self.out / "active.json").read_text(encoding="utf-8"))
        self.assertNotIn("cities", active)
        self.assertEqual(list(active["maps"]), ["sambas"])

    def test_invalid_maps_pointer_starts_fresh(self):
        self.set_pointer({"release_version": 3, "maps": "rusak"})
        self.assertEqual(self.run_cli(), 0)
        active = json.loads((self.out / "active.json").read_text(encoding="utf-8"))
        self.assertEqual(list(active["maps"]), ["sambas"])

    def test_publish_uploads_next_version_and_moves_pointer(self):
        self.set_pointer({"release_version": 3})
        self.assertEqual(self.run_cli("--publish"), 0)
        self.assertEqual(
            self.calls()[-1],
            "release create v4 {} --repo sambasku/asset-3d --title sambas v4".format(
                self.out.resolve() / "maps-sambas.pck"
            ),
        )
        active = json.loads(self.pointer.read_text(encoding="utf-8"))
        self.assertEqual(active["release_version"], 4)

    def test_failed_upload_keeps_old_pointer(self):
        self.set_pointer({"release_version": 3})
        with mock.patch.dict(os.environ, {"FAKE_FAIL": "release"}):
            with contextlib.redirect_stderr(io.StringIO()):
                self.assertEqual(self.run_cli("--publish"), 1)
        active = json.loads(self.pointer.read_text(encoding="utf-8"))
        self.assertEqual(active, {"release_version": 3})

    def test_broken_pointer_version_is_rejected(self):
        self.set_pointer({"release_version": "tiga"})
        with contextlib.redirect_stderr(io.StringIO()) as err:
            self.assertEqual(self.run_cli(), 1)
        self.assertIn("release_version", err.getvalue())
        self.assertFalse(self.log.exists())


if __name__ == "__main__":
    unittest.main()
