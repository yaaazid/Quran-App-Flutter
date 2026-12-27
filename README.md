# Al-Quran

Aplikasi Quran dengan Flutter: satu kode untuk Android, iOS, dan web. Teks dan terjemahannya ada di dalam aplikasi, jadi tetap terbuka tanpa internet. Murottal diputar dari internet.

## Yang bisa dilakukan

- **Baca** per ayat atau bersambung seperti mushaf, dengan penanda juz dan halaman.
- **Dengarkan** per ayat dari lima qari. Ayat yang sedang dibaca ditandai dan layarnya ikut bergulir. Kecepatan bisa diatur, satu ayat bisa diulang untuk menghafal.
- **Cari** nama surah (ejaannya boleh berbeda), arti, kata di terjemahan, atau alamat seperti `2:255`.
- **Simpan** ayat, salin, dan lanjutkan dari ayat terakhir yang dibaca.
- **Atur** ukuran huruf, terjemahan Indonesia atau Inggris, tulisan Latin, dan mode gelap.
- Latar serambinya berganti mengikuti waktu: subuh, siang, senja, malam.

## Menjalankan

Butuh Flutter 3.35 ke atas.

```bash
flutter pub get
flutter run
```

Tes:

```bash
flutter test
```

Membuat versi web:

```bash
flutter build web --base-href "/Quran-App-Flutter/"
```

Setiap push ke `main` juga membangun versi web lewat `.github/workflows/web.yml`. Aktifkan sekali di Settings, Pages, Source: **GitHub Actions**.

## Susunan kode

| Folder | Isi |
| --- | --- |
| `lib/models` | Data Quran, pencarian, juz, dan halaman |
| `lib/services` | Pengaturan, ayat tersimpan, dan pemutar murottal |
| `lib/screens` | Beranda dan halaman baca |
| `lib/widgets` | Kaca, latar serambi, pemutar, dan lembar pengaturan |
| `assets/data` | Teks Arab, terjemahan, dan tulisan Latin |

## Sumber

- Teks Arab dan murottal: [The Quran Project](https://quranapi.pages.dev). Teksnya dicocokkan dengan Quran Encyclopedia lewat [quran-json](https://github.com/risan/quran-json): 6.236 ayat, huruf dasarnya sama semua.
- Terjemahan Indonesia: Kementerian Agama RI, lewat [Quran Encyclopedia](https://quranenc.com/en/browse/indonesian_affairs). Nomor catatan kaki dihapus.
- Terjemahan Inggris: dari The Quran Project.
- Tulisan Latin: [Tanzil](https://tanzil.net/trans/en.transliteration).
- Juz dan halaman: [quran-meta](https://github.com/quran-center/quran-meta), riwayat Hafs.
- Huruf: Scheherazade New dan Plus Jakarta Sans, lisensi SIL OFL.
