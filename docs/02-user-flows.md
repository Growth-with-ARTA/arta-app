# Alur utama

## A. Daftar dan onboarding

```text
Daftar (nama, email, password) → email verifikasi → isi password untuk konfirmasi
→ Menunggu persetujuan → email "akun disetujui" → Masuk
→ Tentang Anda (opsional) → Periode (tanggal gajian) → Dompet dan saldo awal → Beranda
```

Layar "Menunggu persetujuan" menjelaskan bahwa akun akan diperiksa dan kabarnya dikirim lewat email.

Onboarding pendek, muncul selama akun belum punya dompet, dan bisa dilewati dengan "Nanti saja". Status keluarga, dana darurat, dan persetujuan AI diminta saat fiturnya pertama dibuka, dengan penjelasan kenapa dibutuhkan.

## B. Catat pengeluaran (jalur tercepat)

```text
Transaksi → Catat → nominal (keypad langsung terbuka) → kategori → Simpan
```

Di layar lebar tombol Catat selalu ada di sidebar. Setelah kategori dipilih, daftarnya menciut menjadi satu baris sehingga Simpan langsung terlihat. Dompet terakhir dipakai sebagai default. Tanggal default sekarang. Bila tanggalnya sebelum hari ini, muncul sakelar **Saldo tetap** untuk transaksi lama yang sudah termasuk di saldo. Catatan dan merchant opsional. Setelah simpan muncul "Tersimpan" dengan tombol **Urungkan**; tidak ada layar review. Tanpa koneksi alurnya sama: transaksi tersimpan di perangkat bertanda "menunggu sinkron" dan terkirim sendiri nanti.

## C. Transfer dengan admin

```text
Catat → Transfer → dari dompet → ke dompet → nominal
→ biaya admin (opsional) → sakelar "admin dipotong dari nominal" → Simpan
```

Sebelum simpan selalu tampil pratinjau: "Keluar dari BRI Rp101.000, masuk ke GoPay Rp100.000". Tanpa koneksi sama seperti alur B.

## D. Cocokkan saldo

```text
Dompet → Cocokkan saldo → isi saldo asli → Lihat selisih
→ Catat rinciannya (opsional, bisa berulang) → Simpan selisihnya
```

Alur ini butuh koneksi dan semua catatan sudah terkirim, karena selisihnya dihitung server.

Tanpa selisih, hasilnya langsung tersimpan. Bila ada selisih, "Catat rinciannya" membuka lembar Catat dengan dompet dan nominalnya sudah terisi: pengeluaran bila uangnya kurang, pemasukan bila lebih, atau transfer bila utangnya ternyata lebih kecil. Setelah itu selisihnya dihitung lagi, jadi yang tersimpan sebagai penyesuaian hanya sisanya. Beranda mengingatkan bila ada dompet yang belum dicocokkan pada periode ini.

## E. Transaksi berulang

```text
Beranda (jatuh tempo) → Konfirmasi (nominal bisa diubah) atau Lewati
```

Tidak ada pencatatan otomatis, supaya saldo tetap sesuai kenyataan.

## F. Anggaran

```text
Rencana → Anggaran → Tambah → total atau kategori → nominal → Simpan
```

Menampilkan rencana, realisasi, sisa, dan status dengan teks serta ikon.

## G. Tujuan dan kontribusi

```text
Rencana → Tujuan → Tambah → nama, target, prioritas, tenggat (opsional) → Simpan
Detail tujuan → Tambah kontribusi → pindahkan uang (transfer) atau sisihkan saja
```

Estimasi setoran per periode selalu diberi label estimasi.

## H. 50/30/20 dan alokasi

```text
Wawasan → 50/30/20 → aktual di samping benchmark dan periode lalu → rincian kategori
→ rencana alokasi → alasan tiap baris
```

## I. 7 Tangga

```text
Wawasan → 7 Tangga → tangga saat ini → syarat, progres, data yang kurang
→ tombol ke tindakan terkait (mis. buat dompet dana darurat)
```

Tangga yang tidak berlaku ditampilkan sebagai "tidak berlaku". Bila status turun, gunakan bahasa netral. Tangga yang belum bisa dinilai menyebut data yang kurang. Atribusi Ternak Uang tampil di halaman ini dan di Akun, Tentang & kredit.

## J. Compounding

```text
Wawasan → Simulator compounding → setoran awal, bulanan, imbal hasil, durasi, inflasi
→ hasil: total setoran dan nilai akhir terpisah, grafik dan tabel
```

Label "simulasi, bukan jaminan" selalu terlihat.

## K. Tanya ARTA

```text
Tanya → tulis atau pilih contoh pertanyaan, atau lanjutkan percakapan lama
→ "Membaca saldo dompet" → jawaban mengalir → "Dari data ARTA: saldo dompet"
```

```text
Tanya → "kopi 18rb pakai GoPay" → jawaban dengan draf, "belum tersimpan"
→ Simpan (Urungkan tersedia)

Tanya → "bakso 20rb, isi GoPay 50rb dari BCA, parkir 5rb" → satu jawaban, tiga draf
→ Simpan semua, atau Simpan dan Ubah per draf
→ yang belum lengkap: Periksa dan simpan → lembar Catat yang sudah terisi → Simpan
```

Isian yang tidak jelas tertulis "Belum diisi" di draf dan harus dipilih di lembar Catat. Dompet atau kategori yang diisi dari kebiasaan ditandai "(biasanya)". Sesudah disimpan, draf itu berubah menjadi "Tersimpan di Transaksi" dengan tombol Buka transaksi. Ralat ("eh salah, 21rb") mengganti draf sebelumnya untuk transaksi yang sama, jadi hanya satu yang tercatat, juga dari dua perangkat. Membuat draf butuh koneksi; menyimpannya tidak.

Sebelum pertama kali: persetujuan di tab yang sama, dengan apa yang dikirim, kepada siapa, dan batas jawabannya. Dicabut di Akun, Privasi dan AI. Keduanya butuh koneksi. Tombol kirim berubah menjadi berhenti selama menjawab. Saat gagal, terputus, atau dihentikan: alasannya dan tombol coba lagi di bawah pertanyaannya. Saat kuota habis: jelaskan kapan bisa lagi. Pindah layar tidak menghentikan jawaban; keluar dari akun menghentikannya.

Percakapan hanya ada di server. Namanya diganti lewat ikon pensil di kepala percakapan. Setelah persetujuan dicabut, percakapan lama tetap bisa dibaca, diganti namanya, dan dihapus.

## L. Insight

```text
Wawasan → Insight → Minggu, Bulan, Tahun, atau Pilihan → pilih rentang → temuan, penafsiran, saran, batasan
```

Setelah AI disetujui, insight minggu, periode, dan tahun terakhir dibuat sendiri mulai hari kedua sesudah berakhir; yang lebih lama lewat **Buat insight**. Di **Pilihan**, pengguna memilih tanggal awal dan akhir sendiri, paling lama 366 hari dan paling lambat hari ini. Yang diminta sendiri dibatasi 3 per hari. Di bawah setiap temuan ada angka ARTA yang dibahasnya. Bila catatannya berubah, layar mengatakannya dan menawarkan **Buat ulang insight**; isi lamanya tetap terlihat. Tanpa persetujuan, insight lama tetap bisa dibaca. Semuanya butuh koneksi, dan pindah layar tidak menghentikan pembuatan.

## Keluar

```text
Akun → Keluar → (bila ada yang belum terkirim: peringatan) → konfirmasi → data lokal dihapus
```

## M. Hapus akun

```text
Akun → Hapus akun → penjelasan apa yang hilang → tawaran ekspor
→ masukkan password → konfirmasi
```

## N. Menyetujui pendaftaran (admin)

```text
Email "ada pendaftaran baru" → Akun → Setujui pengguna baru
→ Setujui atau Tolak (nama, email, tanggal daftar)
Akun aktif → Cabut akses (dengan konfirmasi)
```

## Uji kegunaan

Minta beberapa orang mencoba tanpa bantuan: mencatat pengeluaran, mencatat top up berbiaya admin, menemukan total pengeluaran periode ini, mencocokkan saldo, membuat anggaran dan tujuan, lalu menjelaskan arti selisih alokasi aktual dengan 50/30/20. Perhatikan apakah mereka paham angka yang ditampilkan.
