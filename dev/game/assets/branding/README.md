# Bejanjang Lok!

![Logo vektor](Bejanjang-Lok.png)

## Pilih format

- **Bejanjang-Lok.editable.svg** — sumber dengan teks aktif dan lima layer Inkscape.
- **Bejanjang-Lok.svg** — vektor siap pakai. Huruf sudah menjadi path sehingga bentuknya tetap sama tanpa memasang font.
- **Bejanjang-Lok.png** — ekspor transparan 1200 × 800 untuk antarmuka game.
- **Bejanjang-Lok.ilustrasi.webp** — alternatif ilustrasi raster dengan detail pohon kelapa dan sampan. Desainnya berbeda dari SVG.

## Mengubah logo

1. Pasang [Open Sans ExtraBold](https://fonts.google.com/specimen/Open+Sans) dengan bobot 800. Buka berkas editable di Inkscape.
2. Buka panel Layers and Objects. Lima layer mengatur daun, Keraton, sungai, judul, dan aksen.
3. Pada layer Judul, ubah dua objek teks di setiap grup baris agar bayangan dan huruf depan tetap sejajar. Ubah ukuran grup bila tulisan lebih panjang.
4. Ganti warna gradasi emas dan gading melalui Gradient Tool. Warna utama memakai hijau gelap `#063638`, emas `#ffcc38`, dan air `#25c9c6`.
5. Simpan sumber sebelum mengekspor versi siap pakai.

```sh
inkscape Bejanjang-Lok.editable.svg --export-text-to-path --export-plain-svg -o Bejanjang-Lok.svg
inkscape Bejanjang-Lok.svg -w 1200 -o Bejanjang-Lok.png
```

## Alternatif ilustrasi

![Ilustrasi](Bejanjang-Lok.ilustrasi.webp)
