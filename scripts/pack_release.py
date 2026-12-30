#!/usr/bin/env python3
"""Buat paket satu kota Bejanjang Lok dengan Godot, lalu terbitkan.

Tanpa argumen: hanya membuat out/kota-sambas.pck dan out/active.json.
Dengan --publish: unggah ke GitHub Release dan perbarui metadata/active.json.
Kota lain di active.json tidak berubah, jadi pemain tidak mengunduhnya ulang.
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

DEFAULT_CITY = "sambas"
# 1 = asset-3d.zip (GLB mentah), 2 = satu kota.pck, 3 = satu paket per kota.
SCHEMA_VERSION = 3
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


def check_city(project: Path, city: str) -> None:
    """Hanya huruf kecil dan angka: aplikasi memakai id ini di nama berkas."""
    known = re.fullmatch(r"[a-z0-9]+", city)
    if not known or not (project / "kota" / city / "kota.json").is_file():
        raise PackError("kota tidak dikenal: " + city)


def build_pack(project: Path, city: str, pack: Path) -> None:
    pack.parent.mkdir(parents=True, exist_ok=True)
    if pack.exists():
        pack.unlink()
    godot = [os.environ.get("GODOT", "godot"), "--headless", "--path", str(project)]
    run(godot + ["--script", "tools/bake.gd"])
    run(godot + ["--import"])
    run(godot + ["--export-pack", "kota-" + city, str(pack)])
    check_pack(pack, project, city)


def check_pack(pack: Path, project: Path, city: str) -> None:
    """Godot bisa keluar 0 walau ekspor gagal, jadi hasilnya diperiksa.

    Kode dan shader harus ikut aplikasi, bukan unduhan: App Review Apple
    2.5.2 melarang mengunduh kode. Path di dalam .pck tersimpan apa adanya,
    jadi cukup dicari sebagai teks.
    """
    data = pack.read_bytes() if pack.is_file() else b""
    if not data.startswith(b"GDPC"):
        raise PackError("Godot tidak menghasilkan paket yang sah")
    for name in ("map.scn", "kota.json"):
        path = "kota/{}/{}".format(city, name)
        if path.encode() not in data:
            raise PackError("isi paket kurang: " + path)
    sabo = project / "kota" / city / "geratak-sabo.scn"
    if sabo.is_file() and "kota/{}/geratak-sabo.scn".format(city).encode() not in data:
        raise PackError("isi paket kurang: kota/{}/geratak-sabo.scn".format(city))
    for other in sorted(p.name for p in (project / "kota").iterdir() if p.is_dir()):
        if other != city and "kota/{}/".format(other).encode() in data:
            raise PackError("kota lain ikut masuk paket: " + other)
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


def describe(project: Path, city: str, pack: Path, version: int, cities: dict) -> dict:
    data = pack.read_bytes()
    content = json.loads((project / "kota" / city / "kota.json").read_text(encoding="utf-8"))
    now = datetime.datetime.now(datetime.timezone.utc)
    return {
        "release_version": version,
        "schema_version": SCHEMA_VERSION,
        "released_at": now.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "cities": {
            **cities,
            city: {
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
    parser = argparse.ArgumentParser(description="Buat dan terbitkan paket satu kota")
    parser.add_argument("--root", default=Path(__file__).resolve().parents[1])
    parser.add_argument("--city", default=DEFAULT_CITY)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args(argv)
    root = Path(args.root).resolve()
    project = root / "dev/godot"
    pack = root / "out" / "kota-{}.pck".format(args.city)
    pointer = root / "metadata/active.json"
    current = json.loads(pointer.read_text(encoding="utf-8")) if pointer.is_file() else {}
    try:
        check_city(project, args.city)
        version = next_release_version(current)
        build_pack(project, args.city, pack)
        active = describe(project, args.city, pack, version, current.get("cities", {}))
        write_json(root / "out/active.json", active)
        if args.publish:
            tag = "v{}".format(version)
            run(
                ["gh", "release", "create", tag, str(pack)]
                + ["--repo", GITHUB_REPO, "--title", "{} {}".format(args.city, tag)]
            )
            write_json(pointer, active)
    except PackError as err:
        print("error:", err, file=sys.stderr)
        return 1
    print(json.dumps(active, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
