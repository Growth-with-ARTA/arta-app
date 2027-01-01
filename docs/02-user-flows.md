# Alur utama

## A. Daftar dan onboarding

```text
Daftar (nama, email, password) → email verifikasi → isi password untuk konfirmasi
→ Menunggu persetujuan → email "akun disetujui" → Masuk
→ Tentang Anda (opsional) → Periode (tanggal gajian) → Dompet dan saldo awal → Beranda
```

Layar "Menunggu persetujuan" menjelaskan bahwa akun akan diperiksa dan kabarnya dikirim lewat email.

Onboarding pendek, muncul selama akun belum punya dompet, dan bisa dilewati dengan "Nanti saja". Pengenalan sebelum masuk ada di [bagian P](#p-pengenalan-dan-arta-maxxing). Status keluarga, dana darurat, dan persetujuan AI diminta saat fiturnya pertama dibuka, dengan penjelasan kenapa dibutuhkan.

## B. Catat pengeluaran (jalur tercepat)

```text
Transaksi → Catat → nominal (keypad langsung terbuka) → kategori → Simpan
```

Di layar lebar tombol Catat selalu ada di sidebar. Empat kategori yang paling sering dipakai dalam 90 hari terakhir ada di depan; sisanya tetap di urutannya. Setelah kategori dipilih, daftarnya menciut menjadi satu baris sehingga Simpan langsung terlihat. Dompet terakhir dipakai sebagai default. Tanggal default sekarang. Bila tanggalnya sebelum hari ini, muncul sakelar **Saldo tetap** untuk transaksi lama yang sudah termasuk di saldo. Catatan dan merchant opsional. Setelah simpan muncul "Tersimpan" dengan tombol **Urungkan**; tidak ada layar review. Tanpa koneksi alurnya sama: transaksi tersimpan di perangkat bertanda "menunggu sinkron" dan terkirim sendiri nanti.

Gaji yang masuk dalam tujuh hari terakhir sebuah periode mendapat pilihan **Gaji ini untuk**: periode berikutnya atau periode sekarang. Yang sudah terpilih adalah periode berikutnya bila periode sekarang sudah punya gaji. Saldo tetap bertambah di hari uangnya masuk. Sesudah gaji berulang dikonfirmasi atau draf Tanya ARTA disimpan, pertanyaan yang sama muncul di lembar **Gaji ini untuk kapan?**. Di detail transaksi, baris "Dihitung untuk Desember" membuka lembar itu lagi. Mengubah tanggal transaksi menghapus pilihannya.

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
Rencana → Tujuan → Tambah → nama, target, untuk apa dan yang dipakai sekarang (opsional), prioritas, tenggat (opsional) → Simpan
Detail tujuan → Tambah kontribusi → pindahkan uang (transfer) atau sisihkan saja
```

Estimasi setoran per periode selalu diberi label estimasi.

## H. 50/30/20 dan alokasi

```text
Wawasan → 50/30/20 → aktual di samping benchmark dan periode lalu → rincian kategori
→ rencana alokasi → satu tindakan untuk hari ini → rencana satu periode → alasan tiap baris
```

Kartu pertama, **Bisa dipindahkan sekarang**, memuat nominal dari `now.suggested`, satu kalimat, dan satu tombol. Urutannya: tagihan periode ini, lalu yang didahulukan tangga saat ini. Keadaan lainnya: menunggu gaji (gaji yang masuk tepat sebelum periodenya bisa langsung dipakai, supaya tidak tercatat dua kali), belum ada yang longgar, dan sudah beres. Kartunya tidak tampil bila rencana yang tersimpan milik periode yang sudah berakhir.

Kartu kedua memuat pemasukan dan tiga bagiannya. Asal tiap angka ada di lipatan "Dari mana angka ini". Selama kebutuhan belum diketahui, layar ini meminta **Biaya hidup sebulan**, dan rencananya muncul di tempat yang sama setelah disimpan. Menyimpannya butuh koneksi.

## I. 7 Tangga

```text
Wawasan → 7 Tangga → tangga saat ini → syarat, progres, data yang kurang
→ tombol ke tindakan terkait (mis. buat dompet dana darurat)
```

Tangga yang tidak berlaku ditampilkan sebagai "tidak berlaku". Bila status turun, gunakan bahasa netral. Tangga yang belum bisa dinilai menyebut data yang kurang. Atribusi Ternak Uang tampil di halaman ini dan di Akun, Tentang dan kredit.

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

```text
Tanya → "gaji akhir bulan saya pakai untuk bulan depan" → jawaban dengan usulan, "belum tersimpan"
→ Simpan → "Diingat ARTA" → Lihat yang diingat

Akun → Privasi dan AI → Yang ARTA tahu tentang Anda → Tambah, atau ketuk satu untuk mengubah atau melupakan
```

Usulan muncul bila Anda menyebut hal yang akan berguna lagi. Usulan yang dibiarkan tidak tersimpan. Biaya hidup sebulan masuk ke profil, dan kartunya menampilkan angka yang sekarang bila berbeda. Layar Yang ARTA tahu tentang Anda juga menampilkan Biaya hidup sebulan dan Penghasilan ke depan, karena keduanya ikut dibaca Tanya ARTA. Isinya hanya ada di server, tetap bisa dibaca dan dihapus setelah persetujuan dicabut, dan butuh koneksi.

Sebelum pertama kali: persetujuan di tab yang sama, dengan apa yang dikirim, kepada siapa, dan batas jawabannya. Dicabut di Akun, Privasi dan AI. Keduanya butuh koneksi. Tombol kirim berubah menjadi berhenti selama menjawab. Saat gagal, terputus, atau dihentikan: alasannya dan tombol coba lagi di bawah pertanyaannya. Saat kuota habis: jelaskan kapan bisa lagi. Pindah layar tidak menghentikan jawaban; keluar dari akun menghentikannya.

Percakapan hanya ada di server. Namanya diganti lewat ikon pensil di kepala percakapan. Setelah persetujuan dicabut, percakapan lama tetap bisa dibaca, diganti namanya, dan dihapus.

## L. Insight

```text
Wawasan → Insight → Minggu, Bulan, Tahun, atau Pilihan → pilih rentang → temuan, penafsiran, saran
```

Setelah AI disetujui, insight minggu, periode, dan tahun yang baru berakhir dibuat sendiri. Yang terlewat tidak dibuat; daftarnya tertutup di **Yang terlewat**, dan pengguna bisa memintanya lewat **Buat insight**. Di **Pilihan**, pengguna memilih tanggal awal dan akhir sendiri, paling lama 366 hari dan paling lambat hari ini. Yang diminta sendiri dibatasi 3 per hari. Angka ARTA yang dibahas tiap temuan, batasan, dan waktu penulisannya ada di **Data dan batasan**, yang tertutup sampai diketuk. Bila catatannya berubah, layar mengatakannya dan menawarkan **Buat ulang insight**; isi lamanya tetap terlihat. Tanpa persetujuan, insight lama tetap bisa dibaca. Semuanya butuh koneksi, dan pindah layar tidak menghentikan pembuatan.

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

## O. Ke mana uang Anda

```text
Beranda → Lihat rinciannya → total, per kategori, kecil tetapi sering, belum tercatat
→ ketuk kategori → pilih beberapa → Pindahkan → kategori tujuan
```

Kartu di Beranda sudah menyebut tiga yang terbesar. Bila periode berjalan masih kosong, yang tampil lebih dulu periode lalu. Pindah kategori bisa diurungkan dan bisa dilakukan tanpa koneksi; angkanya menyusul setelah tersinkron.

Akun yang punya Belanja tetapi belum punya pecahannya mendapat tawaran "Pecah Belanja?". "Pecah" menambahkan empat kategori di kelompok yang sama dengan Belanja, lalu membuka isi Belanja. "Tidak perlu" menutupnya di perangkat itu.

## P. Pengenalan dan ARTA Maxxing

**Pengenalan** menjawab dua hal: ARTA untuk apa, dan bagian mana dipakai untuk apa.

1. Pertama kali ARTA dibuka di sebuah perangkat, `/kenalan` muncul sebelum Masuk: ke mana uang pergi, dompet, mencatat, yang kecil tetapi sering, rencana, dan milik siapa datanya. Tiap halaman menyebut tempatnya di aplikasi.
2. Lanjut, Kembali, atau geser. "Lewati" selalu ada.
3. Halaman terakhir menawarkan "Buat akun" dan "Saya sudah punya akun". Untuk yang sudah masuk, tombolnya "Lengkapi data saya".

Penandanya disimpan di perangkat, bukan di akun, karena saat itu belum ada akun. Orang yang sesinya berakhir langsung ke Masuk, supaya alasannya terbaca. Semua angkanya contoh dan ditulis begitu.

**ARTA Maxxing** (`/akun/maxxing`) menunjukkan apa yang belum diketahui ARTA. Setiap baris yang kosong menyebut kegunaannya, dan ketukan membuka formulir yang sudah ada:

| Data | Dipakai untuk | Dibuka |
|---|---|---|
| Dompet dan utang | semua saldo dan ringkasan | formulir dompet |
| Gaji atau pemasukan | pembanding pengeluaran, rencana alokasi, pengingat | transaksi berulang, langsung Pemasukan |
| Biaya hidup sebulan | rencana alokasi, dana darurat, tangga 3 | lembar Biaya hidup |
| Status dan anak | pengali dana darurat, tangga 5 | Keluarga dan pekerjaan |
| Tanggungan lain | pengali dana darurat | Keluarga dan pekerjaan |
| Pekerjaan | pengali dana darurat | Keluarga dan pekerjaan |
| Dana darurat | target dan kemajuannya | formulir dana darurat |
| Keinginan | rencana alokasi | formulir tujuan |
| Tanggal lahir | umur saat hasil Simulator tercapai | Profil dan periode |

Aturannya: jangan menambah baris yang belum dipakai ARTA. Alasan yang ditulis harus benar. Tidak ada pertanyaan ganda: gaji dibaca dari transaksi berulang, keinginan dari tujuan. Semuanya opsional, dan tidak ada baris yang memblokir fitur.

## Uji kegunaan

Minta beberapa orang mencoba tanpa bantuan: mencatat pengeluaran, mencatat top up berbiaya admin, menemukan total pengeluaran periode ini, mencocokkan saldo, membuat anggaran dan tujuan, lalu menjelaskan arti selisih alokasi aktual dengan 50/30/20. Perhatikan apakah mereka paham angka yang ditampilkan.

## Q. Jeda beli

```text
Rencana → Tunda keinginan → yang diinginkan, harga penuh, yang dipakai sekarang (opsional),
biaya memperbaiki (opsional), alasan (opsional), lama menunggu → Simpan
Waktunya habis → Beranda atau notifikasi bertanya → Beli, Tabung dulu, Tunggu lagi, atau Batal beli
```

- Yang sekarang tampil di samping yang diinginkan, dengan harga penuh dan persentasenya dari rata-rata pendapatan. Keempat pilihannya tampil setara, karena ARTA tidak menyarankan membeli atau tidak.
- Beli membuka lembar Catat yang sudah terisi. Tabung dulu membuat satu tujuan dengan `id` yang sama, sehingga satu keinginan tidak bisa menjadi dua tujuan.
- Sebelum waktunya habis, "Putuskan sekarang" membuka pilihan yang sama.
- "Sudah diputuskan" menyimpan riwayatnya. "Batal beli" selalu disebut perkiraan.
- Semuanya bisa dilakukan tanpa koneksi. Persentase dan jumlah batal beli menunggu hitungan server.

## R. Hari gajian

```text
Gaji tercatat (Catat, gaji berulang, atau draf Tanya ARTA) → "Sisihkan dulu?" → Sisihkan
                                                                             → Lewati
```

- Gaji yang dihitung untuk periode berikutnya tidak membuka lembar ini. Begitu periodenya berjalan, satu baris "Gaji Januari siap dibagi" muncul di Beranda dan membuka Rencana alokasi. Baris itu ada selama gaji sudah masuk dan masih ada yang bisa dipindahkan.
- Bila ada tagihan yang harus dibayar periode ini, lembarnya menjadi "Bayar Paylater dulu?" dengan tombol "Catat pembayaran" dan "Nanti saja".
- Nominalnya tidak pernah lebih dari `now.suggested`.
- Nominal dan tujuannya sudah terisi dari rencana alokasi, jadi cukup satu ketukan. Tanpa rencana, nominalnya sama dengan transfer terakhir ke dompet itu, atau kosong untuk diisi sendiri.
- Tujuannya bisa diganti. Bila dompetnya belum ada, tombolnya menjadi "Buat dompet dan sisihkan".
- Lembarnya mengingatkan bahwa ARTA hanya mencatat; uangnya dipindahkan di aplikasi bank.
- Muncul sekali per periode di tiap perangkat, juga setelah dilewati. Bisa dipakai tanpa koneksi.

## S. Tombol mata

```text
Mata di samping Total uang → semua nominal menjadi Rp•••••• → ketuk lagi untuk menampilkannya
```

- Tab mata ada di tepi kanan setiap layar yang memuat nominal. Di tepi, ia hanya bisa digeser naik turun; ketukan tidak menyamarkan apa pun.
- Ketuk tab itu atau tarik ke tengah → menjadi tombol melayang → ketuk untuk menyamarkan atau menampilkan nominal.
- Tombol melayang bisa ditaruh di mana saja. Lempar atau geser ke tepi kanan → menempel lagi sebagai tab.
- Tempat dan bentuknya diingat di perangkat itu.
- Berlaku di semua layar dan tetap berlaku setelah aplikasi ditutup. Harga pasar tetap terlihat.
- Isian yang sudah terisi baru menampilkan nominalnya saat disentuh.
- Pembaca layar menyebut "nominal disembunyikan".
