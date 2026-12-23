# Handoff ARTA App

Terakhir diperbarui: 2026-12-24.

## Posisi sekarang

- Dokumen aplikasi ada di `docs/`.
- F1.1: proyek Flutter (Android dan web) dengan tema gelap kaca, Figtree, animasi dasar, MVVM, router, tata letak adaptif, klien Dio, format uang dan tanggal, dan ikon. Beranda hanya memeriksa `/health/ready` dan menampilkan kredit. Diuji di dev server web dengan API lokal; APK rilis dengan tema baru berhasil dibangun, tetapi belum dijalankan di HP. CI belum pernah berjalan.
- SQLite offline-first sudah disepakati ([ADR 0005](docs/adr/0005-offline-first-sqlite.md)), belum dibangun (F2.0).
- Pengembangan hanya lewat dev server web, tanpa virtual device.
- Arah desain sudah ditetapkan pengelola; warna persisnya dan ikon menunggu persetujuan.
- Navigasi pil mengambang belum ada karena baru ada satu tujuan; ditambahkan bersama tujuan kedua.

## Langkah berikutnya

Fase dan tugas lengkap ada di [roadmap](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/10-roadmap.md). Di tiap fase, API dikerjakan lebih dulu.

1. Sisa F1.1: commit bila belum dan push (hanya bila diminta), CI hijau, dan persetujuan warna serta ikon. Permintaan dan keputusan yang belum dikonfirmasi ada di [HANDOFF API](https://github.com/Growth-with-ARTA/arta-api/blob/main/HANDOFF.md#masih-terbuka).
2. F1.2 dan F1.3: layar auth, "menunggu persetujuan", dan persetujuan pendaftaran untuk admin, setelah API-nya ada.
3. F1.4: keystore rilis di luar repo dan sebagai secret repo, workflow rilis ([docs/05-release.md](docs/05-release.md)), deploy pertama ke Cloudflare Pages, lalu alamatnya ke `WEB_ORIGINS` dan `WEB_BASE_URL` di API.

## Belum diverifikasi

- Nama proyek Pages yang masih tersedia.
- Streaming chat di web (lihat [docs/04-app-architecture.md](docs/04-app-architecture.md#chat-streaming)).
- Tampilan dan PWA di perangkat iOS sungguhan.
- Tema baru di HP Android sungguhan.
- `drift` di web (diuji di F2.0).

## Rahasia (tidak pernah ada di repo)

| Apa | Disimpan di |
|---|---|
| Keystore rilis dan password-nya | Folder lokal di luar repo, satu cadangan, dan secret GitHub Actions |
| `android/key.properties` | Lokal, di `.gitignore` |
| Login Cloudflare | `wrangler login` di laptop |
