# ARTA App

Aplikasi ARTA untuk Android dan web: catat uang secara manual, lihat ke mana perginya, susun rencana, dan tanya AI berdasarkan data Anda sendiri. Di iOS dipakai lewat web yang dipasang ke layar utama.

**Status (2026-12-24):** rilis terbaru [`v0.4.0`](https://github.com/Growth-with-ARTA/arta-app/releases/tag/v0.4.0), dengan akun dan persetujuan pengguna baru, dompet, utang, kategori, offline-first, transaksi, cocokkan saldo, Beranda, unduh data dan hapus akun, transaksi berulang, anggaran, tujuan, dan indikator kesehatan (F1.0 sampai F4.0). Di `main`, belum dirilis: 50/30/20, 7 Tangga, rencana alokasi, simulator, dan Tanya ARTA (F4.1 sampai F5.1). Mulai dari [HANDOFF.md](HANDOFF.md).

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
