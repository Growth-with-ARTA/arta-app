# Panduan desain

## Karakter

Hitam, tenang, dan nyaris satu warna. Angka dan satu tombol putih adalah yang paling terang di layar; warna hanya muncul bila membawa arti. Geraknya "juicy": hidup, halus, tidak lambat. Nadanya tetap terpercaya, jelas, dan menyemangati; bukan terminal trading.

Acuan dari pengelola adalah sebuah video (tidak disimpan di repo). Warna di bawah diambil dari sampel bingkainya, lalu teks pendukungnya dicerahkan supaya lolos kontras. Yang diambil kesannya, bukan tata letaknya:

- latar hitam murni, kartu abu netral **tanpa garis tepi dan tanpa cahaya warna**;
- label kecil abu di atas angka atau judul besar;
- satu tombol utama putih per kartu;
- lembar buram yang mengambang sedikit dari tepi, isinya menajam sambil naik.

## Palet

Hanya tema gelap. Sumbernya `lib/app/theme.dart`; ubah keduanya bersama. Kontras teks, termasuk di atas lembar, diuji di `test/core_test.dart`.

| Peran | Warna | Dipakai untuk |
|---|---|---|
| Latar | `#000000` | layar |
| Kartu | `#141416` | pengelompokan |
| Isian | `#1C1C1E` | kolom form, kotak ikon, lembar |
| Tombol kedua | `#2C2C2E` | tombol selain yang utama, pilihan aktif |
| Teks | `#FFFFFF` | judul, angka, isi |
| Teks pendukung | `#A1A1A6` | label, keterangan |
| Utama | `#FFFFFF`, teks `#0A0A0B` | tombol utama |
| Kabar baik | `#6FD3A8` | naik, selesai, tersambung |
| Perhatian | `#F2B84B` | antrean, tenggat, koin di logo |
| Error | `#FF8A8A` | kegagalan dan tindakan merusak |
| Fokus | `#4B9BF5` | cincin fokus kolom dan tombol; biru tidak dipakai untuk hal lain |

Jangan menambah cahaya latar, gradasi warna, atau garis tepi pada kartu. Itu yang membuat versi sebelumnya terasa ramai dan murah.

## Permukaan

Semua ada di `lib/app/surfaces.dart`.

- `Panel`: kartu datar, sudut halus (superellipse) 26, jarak antar kartu 12, tepi layar 16.
- `PanelRow`: baris daftar minimal 64 dp, seluruh baris bisa diketuk.
- `showArtaSheet`: satu-satunya permukaan kaca. Isi `#1C1C1E` 78%, blur 28, sudut 36 di semua sisi, jarak 8 dari tepi, latar diredupkan 55%. Banyak `BackdropFilter` membuat Flutter web tersendat.
- `quietButton` untuk tindakan kedua, `dangerButton` hanya untuk konfirmasi yang merusak.

## Gerak

Semua durasi lewat `motion()` di `lib/app/motion.dart`, sehingga menjadi nol bila sistem meminta kurangi gerakan.

| Gerak | Durasi | Kurva |
|---|---|---|
| Masuk layar (`Entrance`): memudar dan naik 16 dp, berurutan tiap 70 ms | 420 ms | `easeOutCubic` |
| Tekan (`Pressable`): mengecil ke 0,97 lalu memantul | 90 ms turun, 320 ms lepas | `easeOutBack` |
| Lembar naik dan turun | 380 ms, 240 ms | `easeOutCubic` |
| Isi lembar menajam (`BlurIn`) | 420 ms | `easeOutCubic` |
| Angka bergulir (`RollingCount`) | 320 ms | `easeOutCubic` |

Menyusul saat datanya ada (F2 dan F4): batang tumbuh dari bawah, garis grafik tergambar. Gerak tidak boleh menunda angka terbaca atau menghalangi ketukan.

## Laws of UX

Dipakai sebagai alasan keputusan, bukan hiasan. Sumber: [lawsofux.com](https://lawsofux.com/).

| Hukum | Penerapannya di ARTA |
|---|---|
| Aesthetic-Usability | Satu sistem warna, sudut, dan jarak di semua layar |
| Jakob | Pola yang sudah dikenal: tombol kembali di kiri atas, avatar membuka Pengaturan, "Lupa password?" di bawah kolomnya |
| Fitts | Tombol utama 54 dp selebar kartu; seluruh baris dan kartu bisa diketuk; tindakan lembar ada di bawah, dekat ibu jari |
| Hick, Choice Overload | Satu tombol putih per kartu; pilihan lain lebih redup atau di lembar |
| Miller, Chunking | Paling banyak tiga angka ringkasan sebaris; isi dikelompokkan per kartu |
| Common Region, Proximity | Kartu menjadi batas kelompok; di dalamnya jarak lebih rapat daripada antar kartu |
| Von Restorff | Putih, hijau, kuning, dan merah jarang muncul, jadi langsung terlihat |
| Doherty | Umpan balik tekan di bawah 100 ms; kerangka isi saat memuat, bukan layar kosong |
| Goal-Gradient | Petunjuk panjang password berubah menjadi centang saat terpenuhi |
| Peak-End | Setiap keputusan ditutup dengan kabar yang menyebut hasilnya |
| Tesler, Postel | Aplikasi merapikan masukan (spasi di email), bukan memarahi pengguna |

Saat menambah layar, isi tabel ini hanya bila keputusannya memang berubah.

## Library UI

Diperiksa 2026-12-24. Kesan premium datang dari token dan gerak di atas, bukan dari paket komponen.

| Paket | Keputusan |
|---|---|
| [`skeletonizer`](https://pub.dev/packages/skeletonizer) 3.0.0 | **dipakai**: kerangka isi saat memuat, dibuat dari widget aslinya |
| `RoundedSuperellipseBorder` (bawaan Flutter) | **dipakai**: sudut halus ala iOS tanpa paket tambahan |
| [`fl_chart`](https://pub.dev/packages/fl_chart) 1.3.2 | calon kuat untuk grafik; diputuskan di fase yang punya data |
| [`shadcn_ui`](https://pub.dev/packages/shadcn_ui) 0.61.2 | tidak: cocok versinya, tetapi membawa gaya sendiri yang harus dilawan |
| [`forui`](https://pub.dev/packages/forui) 0.28.1 | tidak: butuh Flutter 3.50, proyek ini 3.47 |
| [`liquid_glass_widgets`](https://pub.dev/packages/liquid_glass_widgets) 1.32.1 | tidak: di web jatuh ke efek yang lebih sederhana, padahal pengguna iOS memakai web |
| `phosphor_flutter` 2.1.0 | tidak: tidak diperbarui sejak 2024 dan tidak ditandai mendukung web |

## Tipografi

**[Figtree](https://github.com/erikdkennedy/figtree)** karya Erik Kennedy dan para pembuat Figtree, lisensi SIL Open Font License 1.1 (gratis dipakai dan dibundel). Bobot 400, 500, 600, 700 ada di `assets/fonts/` beserta `OFL.txt`, sehingga web tidak mengambil font dari pihak ketiga. Kredit tampil di lembar "Tentang & kredit" dan di halaman lisensi aplikasi.

Angka dan judul besar: bobot 700 dengan jarak huruf sedikit rapat.

## Ikon

- Di aplikasi: Material Icons varian `rounded` yang terisi, kecil dan abu; warna hanya untuk status.
- Ikon aplikasi: huruf "A" putih yang naik seperti puncak grafik, dengan koin emas `#F2B84B` sebagai palang, di atas hitam `#0C0C0D`. Widget `ArtaMark` menggambar bentuk yang sama. Semua ukuran Android dan web dibuat oleh `python tool/make_icons.py` (butuh Pillow). Menunggu persetujuan pengelola.

## Bahasa

- Indonesia yang lugas. Istilah produk seperti "compounding" dan "insight" boleh, dengan penjelasan saat pertama muncul.
- Tidak menghakimi: "Keinginan 38%, di atas pembanding 30%", bukan "Anda boros".
- Data, estimasi, asumsi, dan saran diberi penanda yang berbeda.
- Uang: `Rp1.250.000`. Tanggal: `23 Des 2026`. Persentase tanpa desimal berlebihan.

## Prinsip tampilan

- Beranda terbaca dalam beberapa detik: total uang, ke mana perginya, apa yang perlu perhatian.
- Nominal adalah input utama di form transaksi.
- Grafik hanya bila membantu, selalu dengan judul, periode, satuan, dan nilai yang bisa dibaca.
- Tampilkan nominal bersama persentase.
- Konfirmasi untuk tindakan yang merusak; urungkan untuk tindakan sehari-hari.

## State wajib per layar

Default, loading, kosong (menjelaskan cara memulai), error (dengan coba lagi), sukses, nonaktif, validasi.

Tambahan untuk data offline: menunggu sinkron, gagal sinkron, konflik, dan waktu sinkron terakhir.

Tambahan untuk AI: sedang menjawab, gagal dari penyedia, percakapan kosong, kuota habis, belum menyetujui, dan keterangan batasan jawaban.

## Aksesibilitas

- Di web, semantik diaktifkan saat start dengan `SemanticsBinding.instance.ensureSemantics()`.
- Kontras teks minimal 4,5:1, dihitung juga terhadap lembar kaca di atas tombol putih.
- Target sentuh minimal 48 × 48 dp.
- Teks diperbesar sampai 200% tanpa terpotong.
- Status tidak hanya lewat warna.
- Form memakai label, bukan hanya placeholder.
- Bisa dipakai dengan keyboard di desktop.
- Hormati pengaturan kurangi gerakan.

## Responsif

| Lebar | Tata letak |
|---|---|
| di bawah 900 px | satu kolom, paling lebar 640; navigasi pil mengambang |
| 900 px ke atas | sidebar; dua kolom pada daftar dan detail (mulai F2) |

Tabel berubah menjadi daftar di layar sempit. Navigasi pil muncul setelah ada tujuan kedua.
