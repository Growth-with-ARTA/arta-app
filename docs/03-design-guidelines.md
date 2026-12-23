# Panduan desain

## Karakter

Terpercaya, tenang, jelas, modern, cerdas, menyemangati. Bukan terminal trading: tidak padat, tidak agresif.

Palet, tipografi, dan ikon ditetapkan di F1.1 dan dicatat di dokumen ini.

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

Tambahan untuk AI: sedang menjawab, gagal dari penyedia, percakapan kosong, kuota habis, belum menyetujui, dan keterangan batasan jawaban.

## Aksesibilitas

- Di web, semantik diaktifkan saat start dengan `SemanticsBinding.instance.ensureSemantics()`.
- Kontras teks minimal 4,5:1.
- Target sentuh minimal 48 × 48 dp.
- Teks diperbesar sampai 200% tanpa terpotong.
- Status tidak hanya lewat warna.
- Form memakai label, bukan hanya placeholder.
- Bisa dipakai dengan keyboard di desktop.

## Responsif

| Lebar | Tata letak |
|---|---|
| di bawah 600 px | satu kolom |
| 600 sampai 899 px | satu kolom lebih lebar |
| 900 px ke atas | sidebar; dua kolom pada daftar dan detail |

Tabel berubah menjadi daftar di layar sempit.
