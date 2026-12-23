# ADR 0004: Distribusi

Status: diterima, 2026-12-23

## Keputusan

- Android: APK dibangun dan ditandatangani GitHub Actions saat tag, lalu dirilis di GitHub Releases dengan `GITHUB_TOKEN`. Keystore disimpan sebagai secret repo, plus cadangan lokal.
- Web: Cloudflare Pages, deploy manual dengan `wrangler`.
- Tanpa Play Store untuk MVP.

## Konsekuensi

- Pembaruan APK dipasang manual; pengecekan versi di dalam aplikasi bisa ditambahkan nanti.
- Keystore wajib dicadangkan.
- Cloudflare kini menyarankan Workers untuk proyek baru; Pages tetap didukung dan cukup untuk situs statis. Tinjau bila itu berubah.
