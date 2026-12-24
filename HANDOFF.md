# Handoff ARTA App

Terakhir diperbarui: 2026-12-24.

## Posisi sekarang

- Dokumen aplikasi ada di `docs/`.
- F1.1: proyek Flutter (Android dan web) dengan tema gelap kaca, Figtree, animasi dasar, MVVM, router, tata letak adaptif, klien Dio, format uang dan tanggal, dan ikon. Beranda hanya memeriksa `/health/ready` dan menampilkan kredit. Diuji di dev server web dengan API lokal; APK rilis dengan tema baru berhasil dibangun, tetapi belum dijalankan di HP. Sudah di `main` dan CI hijau (2026-12-24).
- F1.2: layar Masuk, Daftar, Periksa email, Verifikasi, Menunggu persetujuan, Lupa password, dan Atur ulang password; sesi dengan refresh token di penyimpanan aman; penjaga rute. "Keluar" sementara ada di Beranda sampai Akun dibuat di F1.3. Diuji di browser pada lebar desktop dan HP; APK rilis berhasil dibangun, belum dijalankan di HP.
- F1.3: Beranda dasar, Akun, dan Setujui pengguna baru. Persetujuan hanya ada di Akun, tidak di Beranda, atas permintaan pengelola. Diuji di browser pada lebar HP dan desktop: setujui, masuk, lalu cabut akses saat pengguna sedang masuk.
- Tampilan dirombak 2026-12-24 atas permintaan pengelola, dengan warna yang diambil langsung dari video acuan. Aturannya di [panduan desain](docs/03-design-guidelines.md), termasuk Laws of UX dan hasil riset library UI.
- 2026-12-24: pengelola menyetujui arah tampilannya dan meminta kaca yang lebih kuat, logo baru, dan pembukaan beranimasi. Ketiganya sudah dibuat; logonya gunungan yang terbaca sebagai "A" ([panduan desain](docs/03-design-guidelines.md#logo)), disetujui di hari yang sama. Pembukaannya lalu dibuat lebih dramatis (2,6 detik, bisa dilewati dengan ketukan) dan disetujui.
- F1.4 **berjalan**: web tayang di `https://growth-with-arta.pages.dev` (2026-12-24), secret penandatanganan sudah ada, API produksi sudah terpasang, APK menunggu tag `v0.1.0`. Sudah siap: workflow `release.yml`, penandatanganan APK, `web/_headers`, dan manifest.
- SQLite offline-first sudah disepakati ([ADR 0005](docs/adr/0005-offline-first-sqlite.md)), belum dibangun (F2.0).
- Pengembangan hanya lewat dev server web, tanpa virtual device.
- Navigasi pil mengambang belum ada; ditambahkan bersama tab kedua di F2.0. Akun dibuka dari avatar.

## Langkah berikutnya

Fase dan tugas lengkap ada di [roadmap](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/10-roadmap.md). Di tiap fase, API dikerjakan lebih dulu.

1. F1.4 menunggu pengelola; urutannya ada di [HANDOFF API](https://github.com/Growth-with-ARTA/arta-api/blob/main/HANDOFF.md#rilis-pertama).
2. F2.0 bisa dikerjakan tanpa menunggu rilis: dompet, kategori, SQLite, dan navigasi pil.

## Belum diverifikasi

- Nama proyek Pages yang masih tersedia.
- Streaming chat di web (lihat [docs/04-app-architecture.md](docs/04-app-architecture.md#chat-streaming)).
- Tampilan dan PWA di perangkat iOS sungguhan.
- Tema baru, `flutter_secure_storage`, dan APK rilis di HP Android sungguhan.
- Pembukaan beranimasi di HP Android: layar luncur sistem harus hitam polos, lalu logo terbentuk sekali.
- Workflow `release.yml` di GitHub (baru berjalan saat ada tag).
- `drift` di web (diuji di F2.0).

## Rahasia (tidak pernah ada di repo)

| Apa | Disimpan di |
|---|---|
| Keystore rilis dan password-nya | Folder lokal di luar repo, satu cadangan, dan secret GitHub Actions |
| `android/key.properties` | Lokal, di `.gitignore` |
| Login Cloudflare | `wrangler login` di laptop |
