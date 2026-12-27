#!/usr/bin/env python3
from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import os
import subprocess
import sys
import zipfile
from typing import Dict, List, Optional

PACK_NAME = "asset-3d.zip"
SCHEMA_VERSION = 1
AUDIO_SOURCES = (
    ("dev/game/assets/runtime/musik.mp3", "audio/musik.mp3"),
    ("dev/game/assets/runtime/burung.mp3", "audio/burung.mp3"),
)
GITHUB_REPO = "sambasku/asset-3d"


class PackError(Exception):
    pass


def sha256_file(path: str) -> str:
    digest = hashlib.sha256()
    with open(path, "rb") as fh:
        while True:
            chunk = fh.read(1024 * 1024)
            if not chunk:
                break
            digest.update(chunk)
    return digest.hexdigest()


def load_catalog(root: str) -> List[dict]:
    path = os.path.join(root, "catalog.json")
    if not os.path.isfile(path):
        raise PackError("catalog.json tidak ada")
    with open(path, encoding="utf-8") as fh:
        data = json.load(fh)
    if not isinstance(data, list) or not data:
        raise PackError("catalog.json harus array non-kosong")
    return data


def _entry(zip_path: str, src: str) -> Dict[str, object]:
    size = os.path.getsize(src)
    if size <= 0:
        raise PackError("file kosong: " + zip_path)
    return {
        "path": zip_path,
        "src": src,
        "bytes": size,
        "sha256": sha256_file(src),
    }


def validate_tree(root: str) -> List[Dict[str, object]]:
    catalog = load_catalog(root)
    seen = set()
    files: List[Dict[str, object]] = []
    catalog_glb = set()

    for item in catalog:
        if not isinstance(item, dict):
            raise PackError("entri katalog bukan object")
        rel = item.get("path")
        if (
            not isinstance(rel, str)
            or not rel.startswith("assets/")
            or not rel.endswith(".glb")
        ):
            raise PackError("path katalog tidak valid: " + str(rel))
        if rel in seen:
            raise PackError("path katalog dobel: " + rel)
        seen.add(rel)
        catalog_glb.add(rel)
        src = os.path.join(root, rel)
        if not os.path.isfile(src):
            raise PackError("file katalog hilang: " + rel)
        with open(src, "rb") as fh:
            magic = fh.read(4)
        if magic != b"glTF":
            raise PackError("bukan GLB: " + rel)
        entry = _entry(rel, src)
        if item.get("bytes") != entry["bytes"]:
            raise PackError("bytes katalog tidak cocok: " + rel)
        if item.get("sha256") != entry["sha256"]:
            raise PackError("sha256 katalog tidak cocok: " + rel)
        files.append(entry)

    assets_root = os.path.join(root, "assets")
    if os.path.isdir(assets_root):
        for dirpath, _, filenames in os.walk(assets_root):
            for name in filenames:
                if not name.endswith(".glb"):
                    continue
                abs_path = os.path.join(dirpath, name)
                rel = os.path.relpath(abs_path, root).replace(os.sep, "/")
                if rel not in catalog_glb:
                    raise PackError("GLB tidak ada di katalog: " + rel)

    catalog_src = os.path.join(root, "catalog.json")
    files.append(_entry("catalog.json", catalog_src))

    for src_rel, zip_path in AUDIO_SOURCES:
        src = os.path.join(root, src_rel)
        if not os.path.isfile(src):
            raise PackError("audio hilang: " + src_rel)
        files.append(_entry(zip_path, src))

    files.sort(key=lambda row: str(row["path"]))
    return files


def write_pack(
    root: str,
    out_dir: str,
    release_version: int,
    min_app_version: str,
) -> dict:
    files = validate_tree(root)
    os.makedirs(out_dir, exist_ok=True)
    zip_path = os.path.join(out_dir, PACK_NAME)
    if os.path.exists(zip_path):
        os.remove(zip_path)

    with zipfile.ZipFile(zip_path, "w") as zf:
        for row in files:
            info = zipfile.ZipInfo(filename=str(row["path"]))
            info.date_time = (1980, 1, 1, 0, 0, 0)
            info.compress_type = zipfile.ZIP_DEFLATED
            info.create_system = 3
            info.external_attr = 0o644 << 16
            with open(str(row["src"]), "rb") as fh:
                zf.writestr(info, fh.read())

    pack_sha = sha256_file(zip_path)
    pack_size = os.path.getsize(zip_path)
    released_at = (
        datetime.datetime.now(datetime.timezone.utc)
        .replace(microsecond=0)
        .isoformat()
        .replace("+00:00", "Z")
    )
    manifest = {
        "release_version": release_version,
        "schema_version": SCHEMA_VERSION,
        "min_app_version": min_app_version,
        "released_at": released_at,
        "pack": {
            "file": PACK_NAME,
            "size": pack_size,
            "sha256": pack_sha,
        },
        "file_count": len(files),
        "files": [
            {
                "path": row["path"],
                "bytes": row["bytes"],
                "sha256": row["sha256"],
            }
            for row in files
        ],
    }
    write_json(os.path.join(out_dir, "manifest.json"), manifest)
    with open(os.path.join(out_dir, "SHA256SUMS"), "w", encoding="utf-8") as fh:
        fh.write(pack_sha + "  " + PACK_NAME + "\n")
    return manifest


def release_base(version: int) -> str:
    return (
        "https://github.com/"
        + GITHUB_REPO
        + "/releases/download/v"
        + str(version)
    )


def build_active(manifest: dict) -> dict:
    version = int(manifest["release_version"])
    base = release_base(version)
    pack = manifest["pack"]
    return {
        "release_version": version,
        "schema_version": manifest["schema_version"],
        "min_app_version": manifest["min_app_version"],
        "released_at": manifest["released_at"],
        "pack": {
            "file": pack["file"],
            "url": base + "/asset-3d.zip",
            "size": pack["size"],
            "sha256": pack["sha256"],
        },
        "manifest_url": base + "/manifest.json",
    }


def write_json(path: str, payload: dict) -> None:
    parent = os.path.dirname(path)
    if parent:
        os.makedirs(parent, exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(payload, fh, indent=2)
        fh.write("\n")


def next_release_version(root: str) -> int:
    path = os.path.join(root, "metadata", "active.json")
    if not os.path.isfile(path):
        return 1
    with open(path, encoding="utf-8") as fh:
        data = json.load(fh)
    current = data.get("release_version")
    if not isinstance(current, int) or current < 1:
        raise PackError("release_version di active.json tidak valid")
    return current + 1


def run_gh(args: List[str]) -> str:
    proc = subprocess.run(
        ["gh"] + args,
        check=False,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    if proc.returncode != 0:
        raise PackError((proc.stderr or proc.stdout or "gh gagal").strip())
    return proc.stdout


def _current_sha(root: str) -> Optional[str]:
    path = os.path.join(root, "metadata", "active.json")
    if not os.path.isfile(path):
        return None
    with open(path, encoding="utf-8") as fh:
        data = json.load(fh)
    pack = data.get("pack") or {}
    sha = pack.get("sha256")
    return sha if isinstance(sha, str) else None


def publish_release(root, out_dir, manifest, active, force=False):
    current = _current_sha(root)
    if current == manifest["pack"]["sha256"] and not force:
        print("skip publish: sha256 pack sama dengan metadata/active.json")
        return False
    run_gh(["auth", "status"])
    tag = "v" + str(manifest["release_version"])
    try:
        run_gh(["release", "view", tag, "--repo", GITHUB_REPO])
        raise PackError("tag sudah ada: " + tag)
    except PackError as err:
        if str(err).startswith("tag sudah ada"):
            raise
    zip_path = os.path.join(out_dir, PACK_NAME)
    manifest_path = os.path.join(out_dir, "manifest.json")
    sums_path = os.path.join(out_dir, "SHA256SUMS")
    run_gh(
        [
            "release",
            "create",
            tag,
            zip_path,
            manifest_path,
            sums_path,
            "--repo",
            GITHUB_REPO,
            "--title",
            "asset-3d " + tag,
        ]
    )
    write_json(os.path.join(root, "metadata", "active.json"), active)
    print("released", tag)
    print("pointer", os.path.join(root, "metadata", "active.json"))
    return True


def parse_args(argv):
    parser = argparse.ArgumentParser(description="Pack asset-3d.zip")
    parser.add_argument(
        "--root",
        default=os.path.abspath(os.path.join(os.path.dirname(__file__), "..")),
    )
    parser.add_argument("--out", default=None)
    parser.add_argument("--release-version", type=int, default=None)
    parser.add_argument("--min-app-version", default="1.3.7")
    parser.add_argument("--publish", action="store_true")
    parser.add_argument("--force", action="store_true")
    parser.add_argument(
        "--print-next-version",
        action="store_true",
        help="Cetak versi berikutnya lalu keluar",
    )
    return parser.parse_args(argv)


def main(argv=None) -> int:
    args = parse_args(argv)
    root = os.path.abspath(args.root)
    out_dir = os.path.abspath(args.out or os.path.join(root, "out"))
    try:
        version = (
            args.release_version
            if args.release_version is not None
            else next_release_version(root)
        )
        if version < 1:
            raise PackError("release_version harus >= 1")
        if args.print_next_version:
            print(version)
            return 0
        manifest = write_pack(
            root,
            out_dir,
            version,
            args.min_app_version,
        )
        active = build_active(manifest)
        write_json(os.path.join(out_dir, "active.json"), active)
        if args.publish:
            published = publish_release(
                root, out_dir, manifest, active, force=args.force
            )
            if published:
                print("commit + push metadata/active.json hanya jika Tuan minta")
        else:
            print("packed", os.path.join(out_dir, PACK_NAME))
            print("version", version)
            print("sha256", manifest["pack"]["sha256"])
        return 0
    except PackError as err:
        print("error:", err, file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
