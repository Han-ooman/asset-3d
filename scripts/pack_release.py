#!/usr/bin/env python3
"""Buat kota.pck (isi kota Bejanjang Lok) dengan Godot, lalu terbitkan.

Tanpa argumen: hanya membuat out/kota.pck dan out/active.json.
Dengan --publish: unggah ke GitHub Release dan perbarui metadata/active.json.
"""
from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path
from typing import List

PACK_NAME = "kota.pck"
# 1 = asset-3d.zip (GLB mentah), 2 = kota.pck.
SCHEMA_VERSION = 2
GITHUB_REPO = "sambasku/asset-3d"


class PackError(Exception):
    pass


def run(args: List[str]) -> None:
    try:
        code = subprocess.run(args, check=False).returncode
    except FileNotFoundError:
        raise PackError("perintah tidak ditemukan: " + args[0])
    if code != 0:
        raise PackError("gagal ({}): {}".format(code, " ".join(args)))


def build_pack(root: Path, pack: Path) -> None:
    project = root / "dev/godot"
    pack.parent.mkdir(parents=True, exist_ok=True)
    if pack.exists():
        pack.unlink()
    godot = [os.environ.get("GODOT", "godot"), "--headless", "--path", str(project)]
    run(godot + ["--script", "tools/bake.gd"])
    run(godot + ["--import"])
    run(godot + ["--export-pack", "Kota", str(pack)])
    check_pack(pack, project)


def check_pack(pack: Path, project: Path) -> None:
    """Godot bisa keluar 0 walau ekspor gagal, jadi hasilnya diperiksa.

    Kode dan shader harus ikut aplikasi, bukan unduhan: App Review Apple
    2.5.2 melarang mengunduh kode. Path di dalam .pck tersimpan apa adanya,
    jadi cukup dicari sebagai teks.
    """
    data = pack.read_bytes() if pack.is_file() else b""
    if not data.startswith(b"GDPC"):
        raise PackError("Godot tidak menghasilkan paket yang sah")
    for path in ("baked/map.scn", "data/kota.json"):
        if path.encode() not in data:
            raise PackError("isi paket kurang: " + path)
    for name in ["shaders/"] + sorted(p.name for p in project.rglob("*.gd")):
        if name.encode() in data:
            raise PackError("kode ikut masuk paket: " + name)


def next_release_version(pointer: Path) -> int:
    if not pointer.is_file():
        return 1
    current = json.loads(pointer.read_text(encoding="utf-8")).get("release_version")
    if not isinstance(current, int) or current < 1:
        raise PackError("release_version di active.json tidak valid")
    return current + 1


def describe(root: Path, pack: Path, version: int) -> dict:
    data = pack.read_bytes()
    city = json.loads((root / "dev/godot/data/kota.json").read_text(encoding="utf-8"))
    now = datetime.datetime.now(datetime.timezone.utc)
    return {
        "release_version": version,
        "schema_version": SCHEMA_VERSION,
        "released_at": now.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "pack": {
            "file": PACK_NAME,
            "url": "https://github.com/{}/releases/download/v{}/{}".format(
                GITHUB_REPO, version, PACK_NAME
            ),
            "size": len(data),
            "sha256": hashlib.sha256(data).hexdigest(),
            # Harus sama dengan FORMAT di boot.gd milik aplikasi.
            "format": city["format"],
        },
    }


def write_json(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description="Buat dan terbitkan kota.pck")
    parser.add_argument("--root", default=Path(__file__).resolve().parents[1])
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args(argv)
    root = Path(args.root).resolve()
    pack = root / "out" / PACK_NAME
    pointer = root / "metadata/active.json"
    try:
        version = next_release_version(pointer)
        build_pack(root, pack)
        active = describe(root, pack, version)
        write_json(root / "out/active.json", active)
        if args.publish:
            tag = "v{}".format(version)
            run(
                ["gh", "release", "create", tag, str(pack)]
                + ["--repo", GITHUB_REPO, "--title", "asset-3d " + tag]
            )
            write_json(pointer, active)
    except PackError as err:
        print("error:", err, file=sys.stderr)
        return 1
    print(json.dumps(active, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
