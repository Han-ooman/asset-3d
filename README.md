<p align="center">
  <img src="sambasku-v2.svg" alt="SambasKu" width="160" />
</p>

# SambasKu • Bejanjang Lok!

Engine game: **Godot 4.8** di [`dev/godot/`](dev/godot/). Three.js di `dev/game/` adalah prototipe. Status: **deprecated**.

Kota online memakai **relay Rust** di repo terpisah [`sambasku/relay`](https://github.com/sambasku/relay). API hanya mengeluarkan tiket. Relay yang meneruskan posisi dan chat pemain.

Koleksi 138 model GLB dan tiga berkas Blender untuk dunia isometrik Sambas. [Katalog JSON](catalog.json) mencatat ukuran, jumlah mesh, animasi, dan SHA-256 setiap GLB.

| Folder | Isi |
| --- | --- |
| [Godot](dev/godot) | Proyek game. Sumber kebenaran gameplay |
| [Model game](assets/runtime) | Peta, Masjid Jami', dua avatar, dan sampan Bidar |
| [Blender](assets/blender) | Peta, masjid, dan rumah kampung |
| [Eksterior](assets/eksterior) | Keraton, masjid, kampung, vegetasi, sungai, dan bangku senja |
| [Interior](assets/interior) | Rumah, ruang Keraton, masjid empat pintu, dan komponen terpisah |
| [Karakter](assets/karakter) | NPC dan variasi busana statis |
| [Kendaraan](assets/kendaraan) | Sepeda, sampan, dan perahu motor |
| [Prototipe web](dev/README.md) | Three.js. Jangan dikembangkan |

Buka berkas `.blend` di Blender 4.3, atau impor `.glb` lewat File, Import, glTF 2.0. Untuk Godot, impor GLB ke proyek `dev/godot`. Lihat [catatan model](assets/README.md) sebelum mengganti aset game.

## Untuk agen AI

Baca ini sebelum mengubah game atau aset.

1. Engine produksi adalah Godot 4.8, renderer mobile, proyek di `dev/godot/`. Scene pembuka: `boot.tscn`. Gameplay: `main.gd`, `hero.gd`, `hud.gd`, `online.gd`.
2. Three.js (`dev/game/`, `dev/server/`, `dev/game/dist/`) adalah prototipe lama. Jangan menambah fitur, memperbaiki bug gameplay, atau menganggap kode itu sumber kebenaran.
3. Kalau perilaku Godot belum lengkap, bandingkan dengan prototipe hanya sebagai acuan, lalu tulis di Godot.
4. Aset produksi ada di `assets/` dan `catalog.json`. Jangan menduplikasi GLB ke `dev/game/` untuk fitur baru.
5. Aplikasi SambasKu membuka Godot lewat `BejanjangLokActivity`. Isi kota diunduh, lalu dimuat `boot.gd` dari `--pack=`. Tiket online dari API. Posisi dan chat pemain lewat relay Rust (`sambasku/relay`), bukan lewat API, Turso, atau `dev/server/`.
6. Repo ini hanya branch `main`. Jangan menambah engine ketiga.

Aturan lengkap: [AGENTS.md](AGENTS.md).

## Jalankan Godot

Butuh Godot 4.8. Dari root repo ini:

```bash
godot --path dev/godot
```

Bake peta (mesh per petak) sebelum main di editor, kalau folder `dev/godot/baked/` masih kosong:

```bash
godot --headless --path dev/godot --script tools/bake.gd
```

Tanpa argumen, game jalan offline. Untuk uji online, kirim argumen setelah `--`:

```bash
godot --path dev/godot -- --api=https://sambasku-staging.iamutaki.com --relay=wss://relay-sambasku.iamutaki.com --ticket=TICKET
```

Paket kota opsional: `--pack=/path/ke/kota.pck`.

## Relay online (Rust)

Pemain saling melihat lewat layanan **SambasKu Relay**. Kode ada di repo [`sambasku/relay`](https://github.com/sambasku/relay), bahasa **Rust**, jalan di VPS dengan Docker. Di monorepo SambasKu foldernya `relay/`.

Alur singkat:

1. Game minta tiket ke API: `POST /api/v1/bejanjang-lok/ticket`.
2. API mengembalikan `ticket` dan `relay_url` (staging: `wss://relay-sambasku.iamutaki.com`).
3. Godot `online.gd` membuka WebSocket ke `{relay_url}/ws`.
4. Relay memverifikasi tiket, lalu meneruskan pose dan chat. Posisi tidak disimpan di database.

Tanpa `--relay=` dan `--ticket=`, game tetap jalan offline. Server Node di `dev/server/` milik prototipe Three.js. Jangan dipakai untuk kota online.

Detail kunci, tes, dan rilis image: [sambasku/relay](https://github.com/sambasku/relay). Kontrak tiket: docs API Bejanjang Lok di monorepo.

## Prototipe Three.js (deprecated)

Folder `dev/game/` dan `dev/server/` disimpan sebagai arsip prototipe web. Jangan dipakai untuk kerja baru. Catatan lama ada di [dev/README.md](dev/README.md).

## Release untuk aplikasi

Aplikasi SambasKu mengunduh `kota.pck` dari GitHub Release, bukan dari clone git.
Isinya peta, model pemain, audio, dan `data/kota.json`. Kode dan shader ikut aplikasi, bukan paket ini.
Repo ini hanya branch `main`. Tag `vN` bukan branch.

Rilis resmi: tab **Actions**, **Release asset-3d pack**, **Run workflow** (pilih `main`).
Versi naik otomatis. Setiap run membuat rilis baru, jadi jalankan hanya kalau isi kota berubah.

Paket lokal (tanpa Release). Butuh Godot 4.8 di `PATH`, atau isi env `GODOT`:

```bash
python3 scripts/pack_release.py
```

Output: `out/kota.pck` dan `out/active.json`.

Pointer klien: `metadata/active.json` di `main`. Action yang menulis dan push pointer itu setelah Release sukses.

Tes script:

```bash
python3 -m unittest discover -s scripts/tests -v
```
