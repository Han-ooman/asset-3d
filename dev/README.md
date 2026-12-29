<p align="center">
  <img src="../sambasku-v2.svg" alt="SambasKu" width="160" />
</p>

# Bejanjang Lok! - prototipe web (deprecated)

**Deprecated.** Engine aktif adalah Godot 4.8 di [`../godot/`](../godot/). Jangan menambah fitur atau memperbaiki gameplay di folder ini. Three.js di sini hanya arsip prototipe.

Game Three.js dengan layanan ruang dua pemain. Website live berada di https://jelajah-sambas-kota-hidup.luminousjasmine256.chatgpt.site

## Mulai
Versi web sudah dibangun di [game/dist](game/dist). Jalankan `python -m http.server 8080 --directory game/dist` dari folder dev, lalu buka http://localhost:8080. Gunakan server HTTP agar browser dapat memuat model 3D. Edit [world.html](game/src/ui/world.html) dan [race.html](game/src/ui/race.html) lalu build ulang.


## Struktur
- game/src/world memuat logika kota, rumah, profil, animasi, sepeda dan jaringan. game/src/race berisi lomba Bidar.
- game/src/ui memuat HTML dan CSS. game/src/systems berisi fisika, kompas, transparansi dan animasi air.
- game/assets/runtime berisi model dasar, logo, musik instrumental 48 detik dan kicau 18 detik. Musik dan kicau dibuat dengan AI. Hasil ekspor rumah ada di game/assets/interior/rumah. Untuk mengubah interior game edit game/src/world/house.js.
- server memuat Worker, skema D1, migrasi dan uji lokal.

## Mengubah game
Dalam game jalankan npm ci, npm run build dan npm test menggunakan Node 24. Build membuat ulang game/dist. Gunakan node scripts/export.mjs untuk mengekspor ulang komponen prosedural. Cadangkan editan GLB terlebih dahulu.
Untuk solo di browser gunakan python -m http.server 8080 --directory game/dist dari direktori utama. Untuk multiplayer gunakan situs live atau deploy Worker beserta aset statis dist/client dan binding DB. Dari server jalankan node build.cjs setelah build game dan pasang migrasi drizzle berurutan.

## Cara bermain
Pilih Bejanjang Sendiri atau Multiplayer, lalu masuk dengan profil lokal. Pilihan rumah tersimpan bersama profil di perangkat. Dekati rumah dengan berjalan kaki, pilih Jadikan rumahku, lalu dekati ranjang untuk istirahat. Lokasi rumah ditandai di peta. Semua rumah memakai desain interior low-poly yang sama. Penetapan rumah tidak eksklusif. Tombol pengaturan dapat mematikan musik dan efek suara.

## Verifikasi
Lihat UJI-ONLINE.md. Pengujian logika menggunakan klien simulasi dan SQLite. Perlu pengujian tambahan pada GPU perangkat, audio browser dan dua jaringan fisik.

## Sesi lokal
Setelah login berhasil dan nama profil lengkap, membuka ulang game langsung memulai mode solo. Profil lama perlu masuk sekali. Pilih Profil lalu Keluar akun sebelum berbagi perangkat. Sesi tersimpan per browser atau aplikasi dan tidak memulihkan ruang online.
