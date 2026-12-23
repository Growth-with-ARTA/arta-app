# Arsitektur aplikasi

## Struktur

```text
lib/
  main.dart          aktifkan semantik di web
  app/               router, tema, tata letak adaptif
  core/              config, klien API, penyimpanan aman, format uang dan tanggal, error
  features/
    auth/  onboarding/  home/  transactions/  accounts/
    plan/            anggaran, tujuan, berulang
    insights/        kesehatan, 50/30/20, tangga, compounding, insight AI
    chat/  settings/ termasuk persetujuan pendaftaran untuk admin
test/
```

Tiap fitur: `data` (panggilan API dan model), `state` (provider Riverpod), `ui`.

## Konfigurasi

```powershell
flutter run --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://127.0.0.1:8080/api/v1
```

Di emulator Android, API lokal beralamat `10.0.2.2`, bukan `127.0.0.1`.

Tidak ada rahasia di aplikasi. Semua yang dikompilasi bisa dibaca siapa pun.

## Jaringan dan auth

- Dio dengan interceptor: memasang `Authorization`, memperbarui token sekali saat 401, lalu mengulang permintaan.
- Access token di memori. Refresh token di `flutter_secure_storage`. Di web penyimpanannya milik browser, jadi hindari skrip pihak ketiga.
- Error API (`code`, `message`, `fields`) dipetakan ke pesan Indonesia dan validasi form.

## Kirim yang aman diulang

UUID transaksi dibuat di aplikasi sebelum `POST`. Bila jaringan putus, coba lagi dengan UUID yang sama; server tidak menggandakan. MVP tetap butuh koneksi untuk menyimpan ([ADR 0003](adr/0003-online-dulu.md)).

## Uang

`int` rupiah dari API. Format dengan `NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0)`. Di web, `int` Dart aman sampai 2^53, jauh di atas kebutuhan.

## Chat streaming

API mengirim Server-Sent Events lewat `POST`. `EventSource` browser tidak bisa dipakai karena hanya `GET` tanpa header `Authorization`. Adapter Dio bawaan di web menunggu respons selesai, jadi web perlu klien berbasis `fetch` (misalnya paket `fetch_client`). Uji di F5.0; bila bermasalah, tampilkan jawaban utuh dengan indikator menunggu.

## Web

- `web/_headers`: `no-cache` untuk file masuk yang namanya tetap, plus header keamanan.
- `manifest.json` dan ikon untuk dipasang ke layar utama.
- Tata letak lebar mulai 900 px.

## Pengujian

- Unit: format uang, pemetaan error, logika form (termasuk admin dipotong dari nominal).
- Widget: form transaksi, state kosong dan error, label semantik.
- Manual tiap rilis: HP Android, Chrome desktop, Safari iOS.

Paket grafik dipilih di F4.0. Notifikasi pengingat di Android (`flutter_local_notifications`) masuk F3.0.
