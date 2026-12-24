# Arsitektur aplikasi

## Struktur

Yang sudah ada sampai F2.3: `app/`, `core/`, dan `features/` `auth`, `account`, `accounts`, `admin`, `categories`, `home`, `onboarding`, `transactions`. Sisanya rencana.

```text
lib/
  main.dart          aktifkan semantik di web
  app/               router, tema, permukaan, animasi, tata letak adaptif
  core/              config, api/ (klien), db/ (SQLite), sync/ (outbox dan sinkron), format
  features/
    auth/  onboarding/  home/  transactions/
    accounts/        dompet dan utang
    categories/
    plan/            anggaran, tujuan, berulang
    insights/        kesehatan, 50/30/20, tangga, compounding, insight AI
    account/         akun yang sedang masuk (/me)
    admin/           persetujuan pendaftaran
    chat/  settings/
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
- `dioProvider` untuk endpoint tanpa akun, `authorizedDioProvider` untuk yang butuh akun. Permintaan yang bersamaan berbagi satu pembaruan token.
- Tab browser berbagi refresh token, jadi token dibaca ulang dari penyimpanan sebelum dipakai. `409 refresh_conflict` berarti tab lain baru menukarnya: tunggu sebentar lalu baca lagi.
- Aplikasi menyinkron ulang (`/sync`, yang juga membawa `/me`) saat dibuka kembali, jadi akses yang dicabut berakhir tanpa menunggu token kedaluwarsa.
- Hanya penolakan server yang mengakhiri sesi. Tanpa koneksi, pengguna tetap masuk.
- Tautan email memakai alamat ber-`#` bawaan Flutter web: `/#/verifikasi?token=` dan `/#/atur-ulang?token=`. Keduanya terbuka baik sedang masuk maupun tidak.
- `allowBackup` Android dimatikan: kunci perangkat tidak ikut cadangan, jadi token cadangan tidak bisa dibaca.
- Error API (`code`, `message`, `fields`) dipetakan ke pesan Indonesia dan validasi form.

## Offline-first

SQLite (`drift`) adalah sumber data layar; API menyegarkannya ([ADR 0005](adr/0005-offline-first-sqlite.md)). Satu basis data per akun.

| Bagian | Isi |
|---|---|
| `ServerRows` | baris persis seperti dikirim server, JSON per jenis dan `id` |
| `Outbox` | perubahan yang belum diterima server: hanya kolom yang berubah, dan `version` yang dilihat pengguna |
| `Facts` | cursor, profil, dan waktu sinkron terakhir |

- `LocalStore` menggabungkan keduanya: layar menampilkan baris server dengan outbox di atasnya. Membatalkan perubahan berarti menghapus antreannya.
- `SyncViewModel` mengirim outbox berurutan, lalu menarik `/sync`. Dijalankan setelah perubahan, saat aplikasi dibuka kembali, saat layar ditarik, dan tiap 30 detik selama ada yang gagal atau menunggu.
- Tanpa koneksi, `5xx`, dan `429` berarti coba lagi nanti. `409` menjadi pilihan untuk pengguna, penolakan lain menampilkan pesannya; keduanya hanya menahan baris itu sendiri, dan transaksi yang menunjuk dompet atau kategori yang belum diterima server.
- Tiap permintaan sinkron membawa pemilik datanya. Bila tab lain sudah masuk sebagai akun lain, permintaan itu batal, jadi data satu akun tidak pernah terkirim ke akun lain.
- Tab browser berbagi penyimpanan. Sebelum menyimpan jawaban server, aplikasi memeriksa bahwa tab lain belum keluar atau berganti akun.
- Bila server menjawab `reset`, baris yang masih punya perubahan ditawarkan ulang secara utuh, jadi tidak ada yang hilang.
- Angka Beranda diambil dari `/overview` di akhir setiap sinkron dan disimpan sebagai `FactName.overview`, jadi tetap terbaca tanpa koneksi, lengkap dengan tanggal periodenya.
- Saldo selalu angka server terakhir. Dompet menyebut berapa catatan yang belum dihitung di dalamnya.
- Cocokkan saldo tidak lewat outbox: `Reconciler` menyinkron dulu dan menolak bila masih ada antrean.
- Semua transaksi dibaca ke memori lalu disaring di sana. Bila satu akun melewati sekitar 10.000 transaksi, pindahkan penyaringannya ke SQL.
- Layar baru memakai `rowActionsProvider` untuk menulis, `WhenReady` untuk memuat, kosong, dan gagal, serta `ProblemPanel` untuk konflik.
- Menambah jenis data: satu nilai di `RowType`, model, dan ViewModel. Tabel lokal tidak berubah.
- Setelah mengubah tabel: naikkan `schemaVersion`, tulis migrasinya, jalankan `dart run build_runner build`, dan commit `local_database.g.dart` (CI tidak membuatnya).

Tes memakai SQLite di memori (`MemoryDevice` di `test/fakes.dart`).

## Uang

`int` rupiah dari API. Format dengan `NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0)`. Di web, `int` Dart aman sampai 2^53, jauh di atas kebutuhan.

## Chat streaming

API mengirim Server-Sent Events lewat `POST`. `EventSource` browser tidak bisa dipakai karena hanya `GET` tanpa header `Authorization`. Adapter Dio bawaan di web menunggu respons selesai, jadi web perlu klien berbasis `fetch` (misalnya paket `fetch_client`). Uji di F5.0; bila bermasalah, tampilkan jawaban utuh dengan indikator menunggu.

## Web

- `web/_headers`: header keamanan, termasuk CSP yang hanya mengizinkan asal sendiri dan alamat API. Kalau alamat API berubah, ubah juga di sini. Cloudflare Pages sendiri sudah meminta browser memeriksa ulang file setiap kali.
- `manifest.json` dan ikon untuk dipasang ke layar utama.
- `web/sqlite3.wasm` dan `web/drift_worker.js` disajikan dari asal sendiri. Keduanya dari [rilis drift](https://github.com/simolus3/drift/releases) yang versinya sama dengan `drift` di `pubspec.yaml`; perbarui bersama.
- Header `Cross-Origin-Opener-Policy` dan `Cross-Origin-Embedder-Policy` membuat drift memakai OPFS. Tanpa keduanya ia tetap jalan dengan IndexedDB. Akibatnya, sumber dari situs lain tidak bisa dimuat tanpa izin situs itu.
- Panel browser di dalam aplikasi lain bisa memblokir permintaan dari shared worker. Hanya saat pengembangan, aplikasi lalu memakai penyimpanan sederhana yang tidak aman untuk dua tab.
- Memuat ulang halaman tanpa jaringan sama sekali belum bisa, karena berkas aplikasinya sendiri belum disimpan di browser. Data dan antreannya aman. APK tidak terpengaruh.
- Tata letak lebar mulai 900 px.

## Pengujian

- Unit: format uang, pemetaan error, logika form (termasuk admin dipotong dari nominal).
- Widget: form transaksi, state kosong dan error, label semantik.
- Harian: dev server web di lebar HP, tablet, dan desktop.
- Manual tiap rilis: HP Android sungguhan, Chrome desktop, Safari iOS.

Paket grafik dipilih di F4.0. Notifikasi pengingat di Android (`flutter_local_notifications`) masuk F3.0.
