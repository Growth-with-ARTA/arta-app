# Dokumentasi ARTA App

Sumber utama produk, rumus, data, dan API ada di [arta-api/docs](https://github.com/Growth-with-ARTA/arta-api/tree/main/docs). Folder ini hanya menyangkut aplikasi.

| # | Dokumen | Isi |
|---|---|---|
| 1 | [01-information-architecture.md](01-information-architecture.md) | Navigasi, daftar layar, pemetaan ke API |
| 2 | [02-user-flows.md](02-user-flows.md) | Alur utama |
| 3 | [03-design-guidelines.md](03-design-guidelines.md) | Bahasa, tampilan, state, aksesibilitas |
| 4 | [04-app-architecture.md](04-app-architecture.md) | Struktur kode, jaringan, penyimpanan, web |
| 5 | [05-release.md](05-release.md) | APK, Cloudflare Pages, iOS |

| ADR | Keputusan |
|---|---|
| [0001](adr/0001-platform-android-dan-web.md) | Android dan web; iOS lewat PWA |
| [0002](adr/0002-state-dan-jaringan.md) | Riverpod, go_router, Dio |
| [0003](adr/0003-online-dulu.md) | Online dulu (digantikan 0005) |
| [0004](adr/0004-distribusi.md) | APK lewat GitHub Releases, web lewat Pages |
| [0005](adr/0005-offline-first-sqlite.md) | Offline-first dengan SQLite |
| [0006](adr/0006-mvvm-riverpod.md) | MVVM dengan Riverpod |
