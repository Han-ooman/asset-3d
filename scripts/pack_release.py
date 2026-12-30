#!/usr/bin/env python3
"""Buat paket satu id Bejanjang Lok dengan Godot, lalu terbitkan.

Tanpa argumen: hanya membuat out/maps-sambas.pck dan out/active.json.
Dengan --publish: unggah ke GitHub Release dan perbarui metadata/active.json.
Id lain di active.json tidak berubah, jadi pemain tidak mengunduhnya ulang.
"""
from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path
from typing import List

DEFAULT_ID = "sambas"
# 1 = zip GLB, 2 = satu pck, 3 = cities/kota, 4 = maps/<id>/.
SCHEMA_VERSION = 4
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


def check_id(project: Path, pack_id: str) -> None:
    """Hanya huruf kecil dan angka: aplikasi memakai id ini di nama berkas."""
    known = re.fullmatch(r"[a-z0-9]+", pack_id)
    if not known or not (project / "maps" / pack_id / "map.json").is_file():
        raise PackError("id tidak dikenal: " + pack_id)


def build_pack(project: Path, pack_id: str, pack: Path) -> None:
    pack.parent.mkdir(parents=True, exist_ok=True)
    if pack.exists():
        pack.unlink()
    godot = [os.environ.get("GODOT", "godot"), "--headless", "--path", str(project)]
    run(godot + ["--script", "tools/bake.gd"])
    run(godot + ["--import"])
    run(godot + ["--export-pack", "maps-" + pack_id, str(pack)])
    check_pack(pack, project, pack_id)


def check_pack(pack: Path, project: Path, pack_id: str) -> None:
    """Godot bisa keluar 0 walau ekspor gagal, jadi hasilnya diperiksa.

    Kode dan shader harus ikut aplikasi, bukan unduhan: App Review Apple
    2.5.2 melarang mengunduh kode. Path di dalam .pck tersimpan apa adanya,
    jadi cukup dicari sebagai teks.
    """
    data = pack.read_bytes() if pack.is_file() else b""
    if not data.startswith(b"GDPC"):
        raise PackError("Godot tidak menghasilkan paket yang sah")
    folder = project / "maps" / pack_id
    for name in ("map.scn", "map.json"):
        path = "maps/{}/{}".format(pack_id, name)
        if path.encode() not in data:
            raise PackError("isi paket kurang: " + path)
    for extra in sorted(folder.glob("map-*.scn")):
        path = "maps/{}/{}".format(pack_id, extra.name)
        if path.encode() not in data:
            raise PackError("isi paket kurang: " + path)
    for other in sorted(p.name for p in (project / "maps").iterdir() if p.is_dir()):
        if other != pack_id and "maps/{}/".format(other).encode() in data:
            raise PackError("id lain ikut masuk paket: " + other)
    for name in ["shaders/", ".gdshader"] + sorted(p.name for p in project.rglob("*.gd")):
        if name.encode() in data:
            raise PackError("kode ikut masuk paket: " + name)


def next_release_version(pointer: dict) -> int:
    if not pointer:
        return 1
    current = pointer.get("release_version")
    if not isinstance(current, int) or current < 1:
        raise PackError("release_version di active.json tidak valid")
    return current + 1


def describe(project: Path, pack_id: str, pack: Path, version: int, maps: dict) -> dict:
    data = pack.read_bytes()
    content = json.loads((project / "maps" / pack_id / "map.json").read_text(encoding="utf-8"))
    now = datetime.datetime.now(datetime.timezone.utc)
    return {
        "release_version": version,
        "schema_version": SCHEMA_VERSION,
        "released_at": now.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "maps": {
            **maps,
            pack_id: {
                "file": pack.name,
                "url": "https://github.com/{}/releases/download/v{}/{}".format(
                    GITHUB_REPO, version, pack.name
                ),
                "size": len(data),
                "sha256": hashlib.sha256(data).hexdigest(),
                # Harus sama dengan FORMAT di boot.gd milik aplikasi.
                "format": content["format"],
            },
        },
    }


def write_json(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description="Buat dan terbitkan paket satu id")
    parser.add_argument("--root", default=Path(__file__).resolve().parents[1])
    parser.add_argument("--id", "--city", dest="pack_id", default=DEFAULT_ID)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args(argv)
    root = Path(args.root).resolve()
    project = root / "dev/godot"
    pack = root / "out" / "maps-{}.pck".format(args.pack_id)
    pointer = root / "metadata/active.json"
    current = json.loads(pointer.read_text(encoding="utf-8")) if pointer.is_file() else {}
    try:
        check_id(project, args.pack_id)
        version = next_release_version(current)
        build_pack(project, args.pack_id, pack)
        previous = current.get("maps", {})
        if not isinstance(previous, dict):
            previous = {}
        active = describe(project, args.pack_id, pack, version, previous)
        write_json(root / "out/active.json", active)
        if args.publish:
            tag = "v{}".format(version)
            run(
                ["gh", "release", "create", tag, str(pack)]
                + ["--repo", GITHUB_REPO, "--title", "{} {}".format(args.pack_id, tag)]
            )
            write_json(pointer, active)
    except PackError as err:
        print("error:", err, file=sys.stderr)
        return 1
    print(json.dumps(active, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
