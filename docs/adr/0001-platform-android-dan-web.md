# ADR 0001: Android dan web; iOS lewat PWA

Status: diterima, 2026-12-23

## Konteks

Draf awal menyebut web responsive saja. Pola Flutter mobile plus web sudah terbukti di proyek sebelumnya: dipakai di HP, sesekali di laptop, dan pengguna iOS bisa ikut lewat web.

## Keputusan

Satu basis kode Flutter: APK untuk Android, web di Cloudflare Pages untuk desktop dan iOS (dipasang ke layar utama).

## Konsekuensi

- Tidak butuh Mac atau akun developer Apple.
- iOS tidak mendapat fitur native seperti notifikasi lokal.
- Aksesibilitas web harus diaktifkan secara eksplisit.
- Setiap fitur diuji di HP dan browser.

## Alternatif

Web saja (kehilangan pengalaman aplikasi di HP); iOS native (butuh macOS, Xcode, dan biaya tahunan).
