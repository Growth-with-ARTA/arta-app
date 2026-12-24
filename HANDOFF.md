# Handoff ARTA App

Terakhir diperbarui: 2026-12-24.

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
- Panel browser di dalam aplikasi lain bisa menolak shared worker, sehingga build produksi menampilkan "Penyimpanan di perangkat ini tidak bisa dibuka". Uji build produksi di Chrome biasa.

## Langkah berikutnya

Fase dan tugas lengkap ada di [roadmap](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/10-roadmap.md). Di tiap fase, API dikerjakan lebih dulu.

1. **F2.4**: sesi, ekspor, hapus akun, kebijakan privasi. Sisa pemeriksaan F1.4 ada di [HANDOFF API](https://github.com/Growth-with-ARTA/arta-api/blob/main/HANDOFF.md#sisa-dari-f14).

## Belum diverifikasi

- Streaming chat di web (lihat [docs/04-app-architecture.md](docs/04-app-architecture.md#chat-streaming)).
- Tampilan dan PWA di perangkat iOS sungguhan.
- Mencatat transaksi di HP Android sungguhan.
- SQLite di Safari iOS.

## Rahasia (tidak pernah ada di repo)

| Apa | Disimpan di |
|---|---|
| Keystore rilis dan password-nya | Folder lokal di luar repo, satu cadangan, dan secret GitHub Actions |
| `android/key.properties` | Lokal, di `.gitignore` |
| Login Cloudflare | `wrangler login` di laptop |
