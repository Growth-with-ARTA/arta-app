# ARTA App

Aplikasi ARTA untuk Android dan web: catat uang secara manual, lihat ke mana perginya, susun rencana, dan tanya AI berdasarkan data Anda sendiri. Di iOS dipakai lewat web yang dipasang ke layar utama.

**Status (2027-01-01):** M1 sampai M9 selesai dan dirilis; rilis terbaru [`v0.13.0`](https://github.com/Growth-with-ARTA/arta-app/releases/tag/v0.13.0). Isi tiap fase ada di [roadmap](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/10-roadmap.md). Mulai dari [HANDOFF.md](HANDOFF.md).

Backend, aturan bisnis, dan API: [arta-api](https://github.com/Growth-with-ARTA/arta-api)

## Stack

Flutter · Riverpod (MVVM) · go_router · Dio · SQLite (`drift`) untuk offline-first · `flutter_secure_storage` · Cloudflare Pages.

## Menjalankan lokal

Butuh Flutter 3.47 dan [API lokal](https://github.com/Growth-with-ARTA/arta-api#menjalankan-lokal) di port 8080.

Selalu lewat dev server web; jangan menjalankan emulator atau virtual device. Port 8081 sudah diizinkan oleh `WEB_ORIGINS` bawaan API.

```powershell
python tool/serve_web.py
```

Lalu buka `http://localhost:8081`.

## Kredit

Huruf [Figtree](https://github.com/erikdkennedy/figtree) © 2022 The Figtree Project Authors (Erik Kennedy), [SIL Open Font License 1.1](assets/fonts/OFL.txt).

## Dokumen

Urutan baca: [docs/README.md](docs/README.md).

Repo ini publik. Jangan commit keystore, `key.properties`, token, atau data keuangan nyata.
