# AGENTS.md (asset-3d)

Aturan untuk semua agen yang bekerja di repo ini. `README.md` adalah pintu masuk manusia. File ini yang menang kalau ada dokumen lama yang masih menunjuk Three.js.

## Engine

- Engine game Bejanjang Lok adalah **Godot 4.8** di `dev/godot/`.
- Three.js di `dev/game/` dan server di `dev/server/` adalah **prototipe**. Status: **deprecated**.
- Jangan menambah fitur, memperbaiki gameplay, atau merapikan prototipe Three.js kecuali Tuan minta arsip itu secara eksplisit.
- Jangan menambah engine lain (Flutter `flutter_scene`, Babylon, Unity, atau rewrite web).

## Sumber kebenaran

| Topik | Sumber |
| --- | --- |
| Gameplay, kamera, HUD, bake | `dev/godot/` |
| Model GLB dan katalog | `assets/`, `catalog.json` |
| Pack rilis aplikasi | `scripts/pack_release.py`, GitHub Release, `metadata/active.json` |
| Tiket masuk kota | API SambasKu, `POST /api/v1/bejanjang-lok/ticket` |
| Posisi pemain online | relay Rust di repo `sambasku/relay`, bukan API, Turso, atau `dev/server/` |
| Perilaku lama | `dev/game/` hanya sebagai acuan baca |

Kalau Godot dan Three.js beda, Godot yang benar. Port sisa perilaku ke Godot. Jangan hidupkan lagi jalur web.

## Kerja yang boleh

- Ubah `dev/godot/` untuk gameplay, shader, bake, ekspor Android/iOS.
- Ganti atau tambah GLB di `assets/` lalu perbarui `catalog.json`.
- Isi khusus satu kota masuk `dev/godot/kota/<id>/`. Yang dipakai bersama tetap di `baked/`. Baca path lewat `Boot.city_file()`.
- Jaga `kota-<id>.pck` bebas kode dan shader. Apple melarang aplikasi mengunduh kode.
- Kalau bentuk `kota.json` berubah, naikkan `format` di sana, `FORMAT` di `boot.gd`, dan `BejanjangLokPackInfo.format` di repo mobile bersamaan.

## Kerja yang dilarang

- Fitur baru di `dev/game/src/` atau `dev/server/`.
- Mengganti relay Rust dengan server Node prototipe, atau menaruh posisi pemain di API/Turso.
- Mengarahkan README, docs, atau komentar baru ke Three.js sebagai engine aktif.
- Menganggap `dev/game/dist/` sebagai build produksi.

## Git

Repo ini hanya branch `main`. Tag `vN` adalah rilis pack, bukan branch kerja.
