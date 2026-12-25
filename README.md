# SambasKu • Bejanjang Lok!

**[Proyek lengkap](dev/README.md)** · [HTML web](dev/game/dist/index.html) · [Source Three.js](dev/game/src) · [Flutter](dev/lib/main.dart) · [Server multiplayer](dev/server)

Untuk mencoba versi web dari root repo, jalankan `python -m http.server 8080 --directory dev/game/dist` lalu buka http://localhost:8080. Mode multiplayer memerlukan API terpisah.

Koleksi 138 model GLB dan tiga berkas Blender untuk pengembangan dunia isometrik Sambas. [Katalog JSON](catalog.json) mencatat ukuran, jumlah mesh, animasi dan SHA-256 setiap GLB.

| Folder | Isi |
| --- | --- |
| [Model game](assets/runtime) | Peta, Masjid Jami’, dua avatar dan sampan Bidar |
| [Blender](assets/blender) | Peta, masjid dan rumah kampung |
| [Eksterior](assets/eksterior) | Keraton, masjid, kampung, vegetasi, sungai dan bangku senja |
| [Interior](assets/interior) | Rumah, ruang Keraton, masjid empat pintu dan komponen terpisah |
| [Karakter](assets/karakter) | NPC dan variasi busana statis |
| [Kendaraan](assets/kendaraan) | Sepeda, sampan dan perahu motor |

Buka berkas .blend di Blender 4.3 atau impor .glb lewat File → Import → glTF 2.0. Untuk Three.js gunakan GLTFLoader. Lihat [catatan model](assets/README.md) sebelum mengganti aset game.
