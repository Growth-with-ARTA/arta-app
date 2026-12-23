# Arsitektur aplikasi

## Struktur

Rencana. Yang sudah ada di F1.1: `app/`, `core/` (config, klien API, format), dan `features/home`.

```text
lib/
  main.dart          aktifkan semantik di web
  app/               router, tema, kaca, animasi, tata letak adaptif
  core/              config, klien API, SQLite dan outbox, penyimpanan aman, format, error
  features/
    auth/  onboarding/  home/  transactions/  accounts/
    plan/            anggaran, tujuan, berulang
    insights/        kesehatan, 50/30/20, tangga, compounding, insight AI
    chat/  settings/ termasuk persetujuan pendaftaran untuk admin
test/
```

Pola MVVM ([ADR 0006](adr/0006-mvvm-riverpod.md)). Tiap fitur: `data` (model dan repository), `state` (ViewModel: `Notifier` Riverpod), `ui` (View).

Kontrak API dibaca dari Swagger di `/docs` API sebelum layar dibuat.

## Konfigurasi dan dev server

Pengembangan **selalu lewat dev server web**. Jangan menjalankan emulator, simulator, atau virtual device.

```powershell
flutter run -d web-server --web-hostname localhost --web-port 8081 --no-web-resources-cdn
```

`APP_ENV` dan `API_BASE_URL` diisi lewat `--dart-define`; bawaannya cocok untuk API lokal.

Tidak ada rahasia di aplikasi. Semua yang dikompilasi bisa dibaca siapa pun.

## Jaringan dan auth

- Dio dengan interceptor: memasang `Authorization`, memperbarui token sekali saat 401, lalu mengulang permintaan.
- Access token di memori. Refresh token di `flutter_secure_storage`. Di web penyimpanannya milik browser, jadi hindari skrip pihak ketiga.
- Error API (`code`, `message`, `fields`) dipetakan ke pesan Indonesia dan validasi form.

## Offline-first

SQLite (`drift`) adalah sumber data layar; API menyegarkannya. Tulisan masuk ke outbox dengan UUID buatan aplikasi, sehingga aman dikirim ulang ([ADR 0005](adr/0005-offline-first-sqlite.md)). Dibangun mulai F2.0.

## Uang

`int` rupiah dari API. Format dengan `NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0)`. Di web, `int` Dart aman sampai 2^53, jauh di atas kebutuhan.

## Chat streaming

API mengirim Server-Sent Events lewat `POST`. `EventSource` browser tidak bisa dipakai karena hanya `GET` tanpa header `Authorization`. Adapter Dio bawaan di web menunggu respons selesai, jadi web perlu klien berbasis `fetch` (misalnya paket `fetch_client`). Uji di F5.0; bila bermasalah, tampilkan jawaban utuh dengan indikator menunggu.

## Web

- `web/_headers`: `no-cache` untuk file masuk yang namanya tetap, plus header keamanan.
- `manifest.json` dan ikon untuk dipasang ke layar utama.
- Mulai F2.0: `sqlite3.wasm` dan worker `drift` ikut disajikan dari asal sendiri.
- Tata letak lebar mulai 900 px.

## Pengujian

- Unit: format uang, pemetaan error, logika form (termasuk admin dipotong dari nominal).
- Widget: form transaksi, state kosong dan error, label semantik.
- Harian: dev server web di lebar HP, tablet, dan desktop.
- Manual tiap rilis: HP Android sungguhan, Chrome desktop, Safari iOS.

Paket grafik dipilih di F4.0. Notifikasi pengingat di Android (`flutter_local_notifications`) masuk F3.0.
