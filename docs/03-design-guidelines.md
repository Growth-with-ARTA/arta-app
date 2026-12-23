# Panduan desain

## Karakter

Gelap penuh, glassmorphism yang elegan, dan gerak yang terasa "juicy": hidup, memantul halus, tidak lambat. Warna lain boleh muncul sebagai cahaya latar, ikon, dan grafik. Nadanya tetap terpercaya, jelas, dan menyemangati; bukan terminal trading.

Acuan kesan dari pengelola (video, tidak disimpan di repo): latar hitam, kartu bersudut besar, angka besar dengan label kecil, lembar buram yang naik dari bawah sambil latar meredup, angka bergulir, grafik tumbuh, tombol utama pil putih, dan navigasi pil mengambang. Yang diambil kesannya, bukan tata letaknya.

## Palet

Hanya tema gelap. Sumbernya `lib/app/theme.dart`; ubah keduanya bersama. Kontras teks, termasuk di atas kaca, diuji di `test/core_test.dart`.

| Peran | Warna | Teks di atasnya | Dipakai untuk |
|---|---|---|---|
| Latar | `#07080B` | `#F4F6F8`, teks pendukung `#AEB7C3` | layar |
| Primer | `#5EEAC0` (mint) | `#03261D` | pertumbuhan, pilihan aktif |
| Sekunder | `#F2B84B` (emas) | `#2B1C00` | perhatian, koin |
| Tersier | `#A78BFA` (ungu) | `#1E1047` | aksen, grafik |
| Langit | `#6CB6FF` | | cahaya latar, grafik |
| Error | `#FF8A8A` | `#3B0A0A` | kegagalan dan tindakan merusak |

Tombol utama: pil putih (`#F4F6F8`) dengan teks gelap.

## Kaca

- Latar punya cahaya lembut mint, ungu, dan langit (`AmbientBackground`) supaya kaca terlihat.
- Kartu (`GlassCard`): isi putih 6%, garis putih 10%, sudut 24, **tanpa blur**.
- Blur (sigma 24) hanya untuk lembar (`showGlassSheet`) dan bar mengambang. Banyak `BackdropFilter` membuat Flutter web tersendat.
- Lembar: sudut atas 32, ada pegangan, latar diredupkan 60%.

## Gerak

Semua durasi lewat `motion()` di `lib/app/motion.dart`, sehingga menjadi nol bila sistem meminta kurangi gerakan.

| Gerak | Durasi | Kurva |
|---|---|---|
| Masuk layar (`Entrance`): memudar dan naik 16 dp, berurutan tiap 70 ms | 420 ms | `easeOutCubic` |
| Tekan (`Pressable`): mengecil ke 0,97 lalu memantul | 90 ms turun, 320 ms lepas | `easeOutBack` |
| Pergantian state kartu | 320 ms | `easeOutBack` |
| Lembar naik dan turun | 380 ms, 260 ms | bawaan |

Dipakai saat datanya sudah ada (F2 dan F4): angka bergulir per digit, batang tumbuh dari bawah, garis grafik tergambar. Gerak tidak boleh menunda angka terbaca atau menghalangi ketukan.

## Tipografi

**[Figtree](https://github.com/erikdkennedy/figtree)** karya Erik Kennedy dan para pembuat Figtree, lisensi SIL Open Font License 1.1 (gratis dipakai dan dibundel). Bobot 400, 500, 600, 700 ada di `assets/fonts/` beserta `OFL.txt`, sehingga web tidak mengambil font dari pihak ketiga. Kredit tampil di lembar "Tentang & kredit" dan di halaman lisensi aplikasi.

Angka dan judul besar: bobot 700 dengan jarak huruf sedikit rapat.

## Ikon

- Di aplikasi: Material Icons varian `rounded`.
- Ikon aplikasi: huruf "A" putih yang naik seperti puncak grafik, dengan koin emas `#F2B84B` sebagai palang, di atas teal `#0B6E63`. Semua ukuran Android dan web dibuat oleh `python tool/make_icons.py` (butuh Pillow). Menunggu persetujuan pengelola.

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
- Kontras teks minimal 4,5:1, dihitung terhadap warna hasil tumpukan kaca.
- Target sentuh minimal 48 × 48 dp.
- Teks diperbesar sampai 200% tanpa terpotong.
- Status tidak hanya lewat warna.
- Form memakai label, bukan hanya placeholder.
- Bisa dipakai dengan keyboard di desktop.
- Hormati pengaturan kurangi gerakan.

## Responsif

| Lebar | Tata letak |
|---|---|
| di bawah 600 px | satu kolom; navigasi pil mengambang |
| 600 sampai 899 px | satu kolom lebih lebar; navigasi pil mengambang |
| 900 px ke atas | sidebar; dua kolom pada daftar dan detail |

Tabel berubah menjadi daftar di layar sempit. Navigasi pil muncul setelah ada tujuan kedua.
