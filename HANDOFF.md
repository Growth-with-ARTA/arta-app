# Handoff ARTA App

Terakhir diperbarui: 2026-12-24.

## Posisi sekarang

- Dokumen aplikasi ada di `docs/`.
- F1.1: proyek Flutter (Android dan web) dengan tema gelap kaca, Figtree, animasi dasar, MVVM, router, tata letak adaptif, klien Dio, format uang dan tanggal, dan ikon. Beranda hanya memeriksa `/health/ready` dan menampilkan kredit. Diuji di dev server web dengan API lokal; APK rilis dengan tema baru berhasil dibangun, tetapi belum dijalankan di HP. Sudah di `main` dan CI hijau (2026-12-24).
- F1.2: layar Masuk, Daftar, Periksa email, Verifikasi, Menunggu persetujuan, Lupa password, dan Atur ulang password; sesi dengan refresh token di penyimpanan aman; penjaga rute. "Keluar" sementara ada di Beranda sampai Pengaturan dibuat di F1.3. Diuji di browser pada lebar desktop dan HP; APK rilis berhasil dibangun, belum dijalankan di HP.
- SQLite offline-first sudah disepakati ([ADR 0005](docs/adr/0005-offline-first-sqlite.md)), belum dibangun (F2.0).
- Pengembangan hanya lewat dev server web, tanpa virtual device.
- Arah desain sudah ditetapkan pengelola; warna persisnya dan ikon menunggu persetujuan.
- Navigasi pil mengambang belum ada karena baru ada satu tujuan; ditambahkan bersama tujuan kedua.

## Langkah berikutnya

Fase dan tugas lengkap ada di [roadmap](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/10-roadmap.md). Di tiap fase, API dikerjakan lebih dulu.

1. F1.1 selesai; tinggal persetujuan warna dan ikon dari pengelola (tidak menahan F1.3). Permintaan dan keputusan yang belum dikonfirmasi ada di [HANDOFF API](https://github.com/Growth-with-ARTA/arta-api/blob/main/HANDOFF.md#masih-terbuka).
2. F1.3: avatar dan kerangka Pengaturan (pindahkan "Keluar" ke sana), dan persetujuan pendaftaran untuk admin, setelah API-nya ada.
3. F1.4: keystore rilis di luar repo dan sebagai secret repo, workflow rilis ([docs/05-release.md](docs/05-release.md)), deploy pertama ke Cloudflare Pages, lalu alamatnya ke `WEB_ORIGINS` dan `WEB_BASE_URL` di API.

## Belum diverifikasi

- Nama proyek Pages yang masih tersedia.
- Streaming chat di web (lihat [docs/04-app-architecture.md](docs/04-app-architecture.md#chat-streaming)).
- Tampilan dan PWA di perangkat iOS sungguhan.
- Tema baru dan `flutter_secure_storage` di HP Android sungguhan.
- `drift` di web (diuji di F2.0).

## Rahasia (tidak pernah ada di repo)

| Apa | Disimpan di |
|---|---|
| Keystore rilis dan password-nya | Folder lokal di luar repo, satu cadangan, dan secret GitHub Actions |
| `android/key.properties` | Lokal, di `.gitignore` |
| Login Cloudflare | `wrangler login` di laptop |
