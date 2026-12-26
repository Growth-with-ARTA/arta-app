# Handoff ARTA App

Terakhir diperbarui: 2026-12-27.

## Ringkas

- Rilis terbaru `v0.10.2` (F1.0 sampai F9.3, 2026-12-26): web dan [APK](https://github.com/Growth-with-ARTA/arta-app/releases/tag/v0.10.2). Butuh API `v0.10.0`. Terpasang di Samsung A35 sejak 2026-12-27.
- `v0.10.1` dan `v0.10.2` menyusul `v0.10.0` di hari yang sama: mata di tepi layar bisa dikeluarkan menjadi tombol melayang (permintaan pengelola), dan di `v0.10.2` lemparannya kembali ke tepi diperbaiki.
- `v0.8.1` dirilis 2026-12-25: pembaruan Android diunduh di dalam ARTA, bisa dijeda dan dilanjutkan, dan dipasang kapan saja. Versi sebelum itu masih mengunduh lewat browser, jadi unduhan di dalam aplikasi baru terasa pada pembaruan setelah `v0.8.1`.
- `v0.8.2` dirilis 2026-12-25: huruf lebih kecil dan ringan, paragraf panjang rata kiri-kanan (keduanya permintaan pengelola), dan di layar selebar 320 nominal pindah ke bawah nama. Ini pembaruan pertama yang bisa dipakai menguji unduhan di dalam aplikasi dari `v0.8.1`.
- Persetujuan AI dari `v0.6.0` tetap berlaku, atas keputusan pengelola. Teks persetujuannya sekarang menyebut insight.

## Posisi sekarang

- Dokumen aplikasi ada di `docs/`.
- F1.1: proyek Flutter (Android dan web) dengan tema gelap kaca, Figtree, animasi dasar, MVVM, router, tata letak adaptif, klien Dio, format uang dan tanggal, dan ikon. Beranda hanya memeriksa `/health/ready` dan menampilkan kredit. Diuji di dev server web dengan API lokal; APK rilis dengan tema baru berhasil dibangun, tetapi belum dijalankan di HP. Sudah di `main` dan CI hijau (2026-12-24).
- F1.2: layar Masuk, Daftar, Periksa email, Verifikasi, Menunggu persetujuan, Lupa password, dan Atur ulang password; sesi dengan refresh token di penyimpanan aman; penjaga rute. "Keluar" sementara ada di Beranda sampai Akun dibuat di F1.3. Diuji di browser pada lebar desktop dan HP; APK rilis berhasil dibangun, belum dijalankan di HP.
- F1.3: Beranda dasar, Akun, dan Setujui pengguna baru. Persetujuan hanya ada di Akun, tidak di Beranda, atas permintaan pengelola. Diuji di browser pada lebar HP dan desktop: setujui, masuk, lalu cabut akses saat pengguna sedang masuk.
- Tampilan dirombak 2026-12-24 atas permintaan pengelola, dengan warna yang diambil langsung dari video acuan. Aturannya di [panduan desain](docs/03-design-guidelines.md), termasuk Laws of UX dan hasil riset library UI.
- 2026-12-24: pengelola menyetujui arah tampilannya dan meminta kaca yang lebih kuat, logo baru, dan pembukaan beranimasi. Ketiganya sudah dibuat; logonya gunungan yang terbaca sebagai "A" ([panduan desain](docs/03-design-guidelines.md#logo)), disetujui di hari yang sama. Pembukaannya lalu dibuat lebih dramatis (2,6 detik, bisa dilewati dengan ketukan) dan disetujui.
- F1.4 **selesai** (2026-12-24): web di `https://growth-with-arta.pages.dev` dan [APK `v0.1.0`](https://github.com/Growth-with-ARTA/arta-app/releases/tag/v0.1.0) dari `release.yml`. Di Samsung A35 (Android 16): terpasang, layar luncur sistem hitam polos, logo terbentuk sekali, dan layar masuk benar. Mulai pembukaan kedua, median 10 sampai 12 ms per bingkai.
- F2.0 **selesai** (2026-12-24): SQLite dan outbox ([arsitektur](docs/04-app-architecture.md#offline-first)), onboarding, Dompet dan utang, Beranda dengan saldo, Kategori, Profil dan periode, peringatan saat keluar. Diuji di Chrome dengan build dan header produksi pada lebar HP dan desktop.
- Pengembangan hanya lewat dev server web, tanpa virtual device.
- F2.1 dan F2.2 **selesai** (2026-12-24): lembar Catat, Transaksi (daftar, cari, filter, detail, hapus dengan urungkan), navigasi pil, dan cocokkan saldo. Diuji di browser pada lebar HP, HP miring, dan desktop, termasuk mencatat saat API mati.
- `v0.2.0` (F2.0 sampai F2.2) **dirilis 2026-12-24**: web dan [APK](https://github.com/Growth-with-ARTA/arta-app/releases/tag/v0.2.0).
- F2.3 **selesai** (2026-12-24): Beranda lengkap, tata letak seimbang, dan web yang lebih ringan (WebAssembly, latar digambar sekali, berkas disimpan browser). Butuh API dengan `/overview`.
- `v0.3.0` (F2.3) **dirilis 2026-12-24**: web dan [APK](https://github.com/Growth-with-ARTA/arta-app/releases/tag/v0.3.0). Di Samsung A35 diperbarui langsung dari `v0.1.0`: sesi lama tetap masuk, data tersinkron, dan kembali dari latar belakang normal. Belum ada transaksi yang dicatat di sana.
- F2.4 **selesai** (2026-12-24): Perangkat, Unduh data, Hapus akun, dan Kebijakan privasi. Dicoba di Chrome pada build rilis, sampai file terunduh dan akun fiktif terhapus. Uji itu menemukan bahwa Flutter memakai ulang daftar plugin web dari cache, jadi `tool/build_web.py` sekarang membersihkannya. Pakai skrip itu untuk rilis, dan coba fitur yang memakai paket baru di build rilis, karena server debug tidak menunjukkannya.
- F3.0 **selesai** (2026-12-24): tab Rencana dengan transaksi berulang, jatuh tempo di Beranda, dan pengingat Android. Basis data lokal naik ke skema 2, yang menarik ulang semua data sekali.
- Di hari yang sama, atas permintaan pengelola: sidebar yang bisa ditutup, navigasi HP hanya ikon dengan semua menu, kartu tiga dimensi di Beranda, dan Cek pembaruan di Akun.
- F3.1 dan F3.2 **selesai** (2026-12-24): anggaran, tujuan, dan dana darurat di tab Rencana, serta anggaran yang terlampaui di Beranda. Basis data lokal naik ke skema 3. Mengubah urutan tujuan dan pertanyaan dana darurat butuh koneksi; sisanya bisa offline.
- F4.0 **selesai** (2026-12-24): empat indikator di Wawasan. Bersamanya, atas permintaan pengelola: data diri di Profil dan onboarding, sapaan "Halo, Mas Budi" dengan nama depan, harga dolar, emas, dan bitcoin di Beranda, serta tombol Catat pindah dari tengah navigasi ke Transaksi.
- `v0.4.0` (F2.4 sampai F4.0) **dirilis 2026-12-24**: web dan [APK](https://github.com/Growth-with-ARTA/arta-app/releases/tag/v0.4.0). Butuh API `v0.4.0`. Di Samsung A35 diperbarui dengan APK dari rilis itu: sesi lama tetap masuk, dan server menjawab 200 untuk sinkron, ringkasan, serta indikator. Layar barunya di HP belum dilihat.
- F4.1 **selesai** (2026-12-24): layar 50/30/20 dengan pembanding, periode lalu, dan rincian kebutuhan serta keinginan. Diuji di dev server web pada lebar HP dan desktop. Butuh API dengan `/analysis/benchmark`; dengan API lama layarnya mengatakan belum tersedia dan sinkron tetap jalan.
- F4.2 **selesai** (2026-12-24): layar 7 Tangga dengan tangga saat ini, syarat, progres, dan satu tombol ke tindakannya; atribusi dan disclaimer ada di sana dan di Akun, Tentang & kredit. Diuji di dev server web pada lebar HP dan desktop, termasuk saat API mati. Butuh API dengan `/analysis/ladder`; dengan API lama layarnya mengatakan belum tersedia dan sinkron tetap jalan.
- F4.3 **selesai** (2026-12-24): layar Rencana alokasi dengan bagian kebutuhan, keinginan, dan tabungan, yang sudah tercatat di sampingnya, serta alasan tiap baris. Diuji di browser pada lebar HP dan desktop. Butuh API dengan `/analysis/allocation`; dengan API lama layarnya mengatakan belum tersedia dan sinkron tetap jalan.
- 2026-12-24, atas permintaan pengelola: judul transfer memakai panah ("Bank Contoh → Dana Darurat"), dan server lokal memakai build rilis karena build debug terlalu berat. Terukur di Edge dengan data yang sama setelah masuk: memori tab di Beranda 971 MB menjadi 184 MB. Memori GPU tetap sekitar 500 MB setelah berpindah layar. Jangan membatasinya dengan `Skia.setResourceCacheMaxBytes`: di Flutter 3.47 dengan WebAssembly layarnya berhenti di logo.
- F4.4 **selesai** (2026-12-24): Simulator compounding dengan total setoran dan hasil pengembangan terpisah, grafik, dan daftar per tahun. Diuji di browser pada lebar HP dan desktop, termasuk isian salah, teks besar, dan tanpa koneksi. Butuh API dengan `/analysis/compounding`.
- F5.0 **selesai di aplikasi** (2026-12-24): persetujuan AI di Tanya, halaman Privasi dan AI di Akun, kebijakan privasi yang menyebut OpenRouter, dan keputusan [streaming di web](docs/04-app-architecture.md#chat-streaming). Diuji di browser pada lebar HP dan desktop: setuju, tetap setelah dimuat ulang, cabut, dan tanpa koneksi. Butuh API dengan `/me/ai-consent`.
- F5.1 **selesai dibuat** (2026-12-24): `/tanya` (tulis pertanyaan, contoh, daftar percakapan) dan `/tanya/:id` (jawaban mengalir, berhenti, coba lagi, hapus), serta `StreamingAdapter` untuk web. Diuji di Chrome pada lebar HP dan desktop dengan penyedia AI tiruan. Belum diuji di Safari. Butuh API dengan `/conversations`.
- `v0.5.0` (F4.1 sampai F5.1) **dirilis 2026-12-24**: web dan [APK](https://github.com/Growth-with-ARTA/arta-app/releases/tag/v0.5.0). Butuh API `v0.5.0`. Alamat kontak di kebijakan privasi diganti. Di Samsung A35 berkasnya cocok dengan rilis dan aplikasinya terbuka sampai layar masuk. Itu pemasangan baru, karena aplikasi lamanya sudah dihapus dari HP, jadi pembaruan langsung dari `v0.4.0` ke `v0.5.0` (termasuk basis data lokalnya) belum dicoba di HP.
- F5.2 **selesai dibuat di aplikasi** (2026-12-24): sumber di bawah jawaban, lembar isinya, **Buka transaksi**, dan teks persetujuan serta kebijakan privasi yang menyebut indeks pencarian. Diuji dengan tes otomatis dan di browser pada lebar HP bersama API lokal dan penyedia AI tiruan. Butuh API dengan `citations`.
- Diminta pengelola 2026-12-24: harga di Beranda bisa diketuk dan membuka grafiknya (`lib/features/market/`). Diuji dengan tes otomatis dan di browser pada lebar HP dan desktop. Butuh API dengan `/market/history`. Belum dicoba di HP sungguhan.
- Diminta pengelola 2026-12-24: **Traktir kopi** di Akun membuka halaman Saweria tanpa meninggalkan ARTA (`support_sheet.dart`). Saweria menolak ditanam di halaman lain, jadi web memakai jendela kecil (di browser HP menjadi tab) dan Android memakai `webview_flutter` di dalam lembar, dengan alamat situsnya selalu terlihat. Tautan ke aplikasi pembayaran dibuka di aplikasinya. Diuji dengan tes otomatis dan di Chrome sampai halaman Saweria terbuka; tidak ada pembayaran yang dicoba.
- F5.3 **selesai dibuat di aplikasi** (2026-12-25): `/wawasan/insight` dan `/wawasan/insight/:period`, serta teks persetujuan dan kebijakan privasi yang menyebut insight. Kartu "Segera hadir" dihapus. Diuji dengan tes otomatis dan di Chrome pada lebar HP dan desktop dengan penyedia AI tiruan. Butuh API dengan `/insights`. Belum dicoba di HP sungguhan.
- `v0.7.0` (F5.3) **dirilis 2026-12-25**: web dan [APK](https://github.com/Growth-with-ARTA/arta-app/releases/tag/v0.7.0). Butuh API `v0.7.0`.
- F5.4 **selesai dibuat di aplikasi** (2026-12-25), versi 0.8.0. Isinya: insight per minggu, bulan, tahun, dan tanggal pilihan (`/wawasan/insight/:range`), ganti nama percakapan, kalender di Rencana, seluruh lebar layar dipakai di desktop, kartu Beranda diam, dan tanda kurung dihapus. Diuji dengan tes otomatis dan di Chrome pada lebar 390, 1280, dan 1917 dengan penyedia AI tiruan. Butuh API dengan migrasi 15. Belum dicoba di HP sungguhan.
- Setelah isi halaman memendek jauh, lapisan aksesibilitas Flutter web bisa tertinggal dari gambarnya sampai halaman digulir. Tab Tanya mengatasinya dengan `ValueKey` pada `ArtaPage`, sehingga halamannya mulai lagi dari atas.
- Jangan menjalankan `tool/build_web.py` dan `flutter build apk` bersamaan: keduanya memakai folder build yang sama dan salah satunya gagal.
- 2026-12-24, perapian atas permintaan pengelola, sebelum F4.4: arah impor antarfolder dibetulkan dan dijaga tes ([arsitektur](docs/04-app-architecture.md#struktur)), `account` menjadi `profile`, komponen bersama pindah ke `lib/shared/`, dan aturan formulir Catat pindah ke `TransactionDraft`. Nama yang tersimpan di perangkat tidak berubah.
- Di hari yang sama, web dibuat lebih ringan. Panel memakai `Clip.hardEdge`, dan `Entrance` hanya menggambar ulang. Setelah 12 kali pindah layar di Edge (1700 x 950, data sama), dibanding build yang sama tanpa perubahan itu: tab sekitar 210 menjadi 180 MB, puncak GPU sekitar 460 menjadi 380 sampai 400 MB. Di lebar HP hampir tidak berubah. Peramban kosong saja sudah memakai sekitar 120 MB GPU. Yang dicoba dan tidak banyak menolong: membuang blur navigasi, latar, atau garis tepi kaca. Mematikan semantik menolong, tetapi menghilangkan akses pembaca layar.
- F6.3 **selesai dibuat di aplikasi** (2026-12-25), dirilis di `v0.9.0`: sakelar "Saldo tetap" di lembar Catat dan pengingat mencatat pukul 20.15 di Android ([arsitektur](docs/04-app-architecture.md#pengingat-dan-pembaruan)). Sakelarnya diuji dengan tes otomatis dan di browser pada lebar HP bersama API lokal. Pengingatnya baru diuji dengan tes otomatis. Butuh API dengan migrasi 16.
- F7.0 **selesai dibuat di aplikasi** (2026-12-25), dirilis di `v0.9.0`: draf transaksi di bawah jawaban Tanya ARTA, disimpan lewat lembar Catat ([alur](docs/02-user-flows.md#k-tanya-arta)). Diuji dengan tes otomatis dan di browser pada lebar HP bersama API lokal. Butuh API dengan migrasi 17.
- F7.1 **selesai dibuat di aplikasi** (2026-12-25): beberapa draf dalam satu jawaban, transfer, Simpan langsung dari kartu, dan tanda "(biasanya)" untuk isian dari kebiasaan (`lib/features/chat/ui/draft_cards.dart`). Diuji dengan tes otomatis dan di browser pada lebar HP bersama API lokal dan penyedia AI tiruan. Butuh API dengan migrasi 19.
- F9.0 **selesai dibuat di aplikasi** (2026-12-26), dirilis di `v0.10.0`: layar Ke mana uang Anda (`lib/features/spending/`), tawaran Pecah Belanja, pindah beberapa transaksi sekaligus, dan kategori yang sering dipakai di depan. Diuji dengan tes otomatis dan di browser pada lebar HP dan desktop bersama API lokal. Butuh API dengan `/analysis/spending`; dengan API lama layarnya mengatakan belum tersedia dan sinkron tetap jalan. Belum dicoba di HP.
- F9.0a **selesai dibuat di aplikasi** (2026-12-26), dirilis di `v0.10.0`, diminta pengelola sebelum F9.1: pengenalan `/kenalan` sebelum masuk dan ARTA Maxxing di Akun ([alur](docs/02-user-flows.md#p-pengenalan-dan-arta-maxxing)). Bersamanya: pertanyaan tanggungan dan pekerjaan di dana darurat, serta umur di hasil Simulator. Butuh API dengan migrasi 21.
- F9.1 **selesai dibuat di aplikasi** (2026-12-26), dirilis di `v0.10.0`: Jeda beli di Rencana, pertanyaannya di Beranda, dan pengingat Android ([alur](docs/02-user-flows.md#q-jeda-beli)). Basis data lokal naik ke skema 4, yang menarik ulang semua data sekali. Butuh API dengan migrasi 22. Diuji dengan tes otomatis dan di browser pada lebar HP dan desktop. Belum dicoba di HP.
- F9.2 **selesai dibuat di aplikasi** (2026-12-26), dirilis di `v0.10.0`: lembar "Sisihkan dulu?" setelah gaji tercatat, dari lembar Catat, gaji berulang, atau draf chat (`lib/features/payday/`, [alur](docs/02-user-flows.md#r-hari-gajian)). Belum dicoba di HP.
- F9.3 **selesai dibuat di aplikasi** (2026-12-26), dirilis di `v0.10.0`: tombol mata di Beranda, dan mata di tepi kanan setiap layar bernominal yang bisa dikeluarkan menjadi tombol melayang (`v0.10.1`, [cara kerjanya](docs/04-app-architecture.md#uang)). `test/hidden_amounts_test.dart` membuka setiap layar dan gagal bila ada nominal yang tertulis atau dibacakan; layar baru harus didaftarkan di sana. Belum dicoba di HP dan dengan TalkBack.
- Server lokal sekarang `tool/serve_web.py`, dengan berkas WebAssembly 3,8 MB, bukan 12 MB seperti `flutter run --release`. Produksi sudah memakai yang kecil sejak F2.3.
- Panel browser di dalam aplikasi lain bisa menolak shared worker, sehingga build produksi menampilkan "Penyimpanan di perangkat ini tidak bisa dibuka". Uji build produksi di Chrome biasa.

## Langkah berikutnya

Fase dan tugas lengkap ada di [roadmap](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/10-roadmap.md). Di tiap fase, API dikerjakan lebih dulu.

1. M1 sampai M9 sudah dirilis; belum ada milestone berikutnya yang disepakati. Diperiksa di Samsung A35 (Android 17) 2026-12-27 lewat `adb`: Cek pembaruan, Ke mana uang Anda, lembar Jeda beli, ARTA Maxxing, draf di Tanya ARTA sampai lembar Catat, dan tombol mata (tarik pelan dan cepat dari tepi, geser, lempar, naik turun) tanpa memicu gestur kembali Android. Notifikasi 20.15 tercatat muncul 2026-12-26. Tidak ada yang disimpan, jadi Simpan draf, Jeda beli sampai diputuskan, lembar "Sisihkan dulu?", dan pengenalan sebelum masuk belum dicoba di HP.
2. Sisa pemeriksaan F1.4 dan butir untuk pengelola ada di [HANDOFF API](https://github.com/Growth-with-ARTA/arta-api/blob/main/HANDOFF.md#langkah-berikutnya).

Setiap rilis: naikkan versi di `pubspec.yaml` dan `AppConfig.version` bersama, pasang API lebih dulu, lalu ikuti [docs/05-release.md](docs/05-release.md). APK untuk HP pengelola diambil dari rilis GitHub, jadi kunci di laptop tidak perlu dipakai.

## Belum diverifikasi

- Streaming chat di Safari dan di Android (di Chrome sudah; lihat [docs/04-app-architecture.md](docs/04-app-architecture.md#chat-streaming)).
- Tampilan dan PWA di perangkat iOS sungguhan.
- Mencatat transaksi dan menyimpan file unduhan di HP Android sungguhan.
- Unduh data di Safari iOS.
- Unduhan pembaruan di dalam aplikasi (`v0.8.1`) di HP Android sungguhan: jeda, lanjut setelah ARTA ditutup, dan pemasang yang terbuka. Yang sudah diuji: jeda dan lanjut dengan APK `v0.8.0` asli dari GitHub (dijalankan di laptop), APK-nya bisa dibangun, dan web tetap jalan.
- `v0.6.0` di Samsung A35: terpasang sebagai pembaruan langsung dari `v0.5.0` (2026-12-24), tetapi belum dibuka. Yang perlu dilihat: sesi tetap masuk, grafik harga, sumber jawaban, dan lembar Traktir kopi (tampil, bisa digulir, kolom isian tidak tertutup keyboard).
- SQLite di Safari iOS.
- Pengingat pukul 20.15 yang tetap ada setelah HP dimulai ulang tanpa membuka ARTA.
- TalkBack dengan suara. Dari label yang dibaca Android di layar yang diperiksa, semua tombol bernama dan nominal tersamar. Di Rencana, kalimat dari beberapa kartu yang masih kosong menyatu menjadi satu bacaan panjang; belum diperbaiki.

## Rahasia (tidak pernah ada di repo)

| Apa | Disimpan di |
|---|---|
| Keystore rilis dan password-nya | Folder lokal di luar repo, satu cadangan, dan secret GitHub Actions |
| `android/key.properties` | Lokal, di `.gitignore` |
| Login Cloudflare | `wrangler login` di laptop |
