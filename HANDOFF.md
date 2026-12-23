# Handoff ARTA App

Terakhir diperbarui: 2026-12-23.

## Posisi sekarang

- Dokumen aplikasi ada di `docs/`. Belum ada proyek Flutter.

## Langkah berikutnya

Fase dan tugas lengkap ada di [roadmap](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/10-roadmap.md). Di tiap fase, API dikerjakan lebih dulu.

1. F1.1: `flutter create` dengan `applicationId` `app.arta.finance` (tidak bisa diganti setelah dipasang orang), tema, router, tata letak adaptif, `--dart-define`.
2. F1.2 dan F1.3: layar auth, "menunggu persetujuan", dan persetujuan pendaftaran untuk admin, setelah API-nya ada.
3. F1.4: keystore rilis di luar repo dan sebagai secret repo, workflow rilis ([docs/05-release.md](docs/05-release.md)), deploy pertama ke Cloudflare Pages, lalu alamatnya ke `WEB_ORIGINS` dan `WEB_BASE_URL` di API.

## Belum diverifikasi

- Nama proyek Pages yang masih tersedia.
- Streaming chat di web (lihat [docs/04-app-architecture.md](docs/04-app-architecture.md#chat-streaming)).
- Tampilan dan PWA di perangkat iOS sungguhan.

## Rahasia (tidak pernah ada di repo)

| Apa | Disimpan di |
|---|---|
| Keystore rilis dan password-nya | Folder lokal di luar repo, satu cadangan, dan secret GitHub Actions |
| `android/key.properties` | Lokal, di `.gitignore` |
| Login Cloudflare | `wrangler login` di laptop |
