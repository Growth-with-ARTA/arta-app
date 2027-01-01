# Arsitektur aplikasi

## Struktur

Dibagi per fitur, lalu per lapisan di dalam fiturnya.

```text
lib/
  main.dart          aktifkan semantik di web
  app/               router, kerangka navigasi, pembukaan
  shared/            tema, permukaan, animasi, isian, dan bagian layar yang dipakai banyak fitur
  core/              api/ (klien), session/ (sesi dan token), db/ (SQLite), sync/ (outbox dan sinkron), format
  features/
    auth/            layar masuk, daftar, dan password
    onboarding/  home/  transactions/  categories/
    accounts/        dompet dan utang
    overview/        angka periode ini dari /overview, tanpa layar sendiri
    plan/            anggaran, tujuan, berulang
    insights/        kesehatan, 50/30/20, tangga, alokasi, compounding, insight (hanya di server)
    profile/         akun yang sedang masuk (/me)
    payday/          lembar "Sisihkan dulu?" setelah gaji tercatat
    market/          grafik harga dolar, emas, dan bitcoin
    admin/           persetujuan pendaftaran
    chat/            Tanya ARTA: percakapan dan yang diingat ada di server, tidak disimpan di perangkat
test/
```

Pola MVVM ([ADR 0006](adr/0006-mvvm-riverpod.md)). Tiap fitur: `data` (model dan repository), `state` (ViewModel: `Notifier` Riverpod), `ui` (View).

Arah impor, dijaga `test/architecture_test.dart`:

- `core` hanya mengenal dirinya sendiri, `shared` hanya `core`, dan fitur tidak mengenal `app`.
- `data` tidak mengenal `state` maupun `ui`; `state` tidak mengenal `ui`.
- Layar tidak menyentuh `core/db`. Jenis barisnya ada di `core/row_type.dart`. Nama di `RowType`, `FactName`, dan `Problem` tersimpan di perangkat pengguna, jadi jangan diganti.
- `data` dan `state` dua fitur tidak boleh saling membutuhkan. `ui` boleh membuka layar fitur lain: Dompet membuka formulir Catat, dan formulir Catat bisa menambah dompet.

Aturan isian yang tidak butuh layar ditulis di kelas biasa, seperti `TransactionDraft`, supaya bisa diuji langsung.

Kontrak API dibaca dari Swagger di `/docs` API sebelum layar dibuat.

## Konfigurasi dan dev server

Pengembangan **selalu lewat dev server web**. Jangan menjalankan emulator, simulator, atau virtual device.

```powershell
python tool/serve_web.py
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
| `Facts` | cursor, profil, waktu sinkron terakhir, angka Beranda, dan pilihan di perangkat ini (sidebar, pengingat) |

- `LocalStore` menggabungkan keduanya: layar menampilkan baris server dengan outbox di atasnya. Membatalkan perubahan berarti menghapus antreannya.
- `SyncViewModel` mengirim outbox berurutan, lalu menarik `/sync`. Dijalankan setelah perubahan, saat aplikasi dibuka kembali, saat layar ditarik, dan tiap 30 detik selama ada yang gagal atau menunggu.
- Tanpa koneksi, `5xx`, dan `429` berarti coba lagi nanti. `409` menjadi pilihan untuk pengguna, penolakan lain menampilkan pesannya; keduanya hanya menahan baris itu sendiri, dan transaksi yang menunjuk dompet atau kategori yang belum diterima server.
- Tiap permintaan sinkron membawa pemilik datanya. Bila tab lain sudah masuk sebagai akun lain, permintaan itu batal, jadi data satu akun tidak pernah terkirim ke akun lain.
- Tab browser berbagi penyimpanan. Sebelum menyimpan jawaban server, aplikasi memeriksa bahwa tab lain belum keluar atau berganti akun.
- Bila server menjawab `reset`, baris yang masih punya perubahan ditawarkan ulang secara utuh, jadi tidak ada yang hilang.
- Angka Beranda diambil dari `/overview` di akhir setiap sinkron dan disimpan sebagai `FactName.overview`, jadi tetap terbaca tanpa koneksi, lengkap dengan tanggal periodenya.
- Saldo selalu angka server terakhir. Dompet menyebut berapa catatan yang belum dihitung di dalamnya.
- Cocokkan saldo tidak lewat outbox: `SyncViewModel.sendEverything` menyinkron dulu dan menolak bila masih ada antrean. Unduh data memakai cara yang sama, supaya filenya lengkap.
- Menyimpan file memakai `file_picker` (dialog simpan di Android, unduhan di browser). Hapus akun baru mengosongkan perangkat setelah server menjawab berhasil.
- Semua transaksi dibaca ke memori lalu disaring di sana. Bila satu akun melewati sekitar 10.000 transaksi, pindahkan penyaringannya ke SQL.
- Layar baru memakai `rowActionsProvider` untuk menulis, `WhenReady` untuk memuat, kosong, dan gagal, serta `ProblemPanel` untuk konflik.
- Menambah jenis data: satu nilai di `RowType` setelah jenis yang ditunjuknya, model, ViewModel, dan **naikkan `schemaVersion`**. Aplikasi versi lama melewati jenis yang tidak dikenalnya sambil memajukan cursor, jadi setelah diperbarui semuanya harus ditarik ulang; migrasinya menghapus cursor. Tabel lokal tidak berubah.
- Konfirmasi dan lewati transaksi berulang tidak lewat outbox (`Occurrences`): sinkron dulu, kirim `due` yang dilihat pengguna, lalu sinkron lagi. Membuat dan mengubah aturannya tetap bisa tanpa koneksi.
- Setelah mengubah tabel: naikkan `schemaVersion`, tulis migrasinya, jalankan `dart run build_runner build`, dan commit `local_database.g.dart` (CI tidak membuatnya).

Tes memakai SQLite di memori (`MemoryDevice` di `test/fakes.dart`).

## Pengingat dan pembaruan

- Pengingat (`lib/features/plan/state/reminders.dart`) hanya di Android, mati sampai pengguna menyalakannya di Rencana. `reminderPlanProvider` menyusun ulang notifikasi pukul 08.00 setiap aturan atau keinginan berubah, dan menghapus semuanya saat keluar atau hapus akun. Isinya tidak menyebut nominal. Waktunya boleh meleset beberapa menit, jadi tidak butuh izin alarm tepat waktu.
- Pengingat mencatat memakai jalur yang sama: satu notifikasi berulang setiap pukul 20.15 waktu HP, juga bila hari itu sudah ada catatan. Izinnya diminta sekali, setelah ada transaksi pertama, dan jawabannya menjadi isi sakelar di Akun (`FactName.dailyReminder`).
- Cek pembaruan: Android membaca rilis terbaru di GitHub dan mengunduh APK-nya di dalam aplikasi; web membaca `version.json` dari alamatnya sendiri lalu menawarkan muat ulang. Memakai Dio tersendiri, supaya token tidak pernah terkirim ke GitHub.
- Unduhan pembaruan (`lib/features/profile/state/update_download.dart`) bisa dijeda dan dilanjutkan, juga setelah koneksi putus atau ARTA ditutup: bagian yang sudah ada disimpan sebagai `arta-<versi>.part`, lalu sisanya diminta dengan `Range`. Setelah utuh, SHA-256-nya dicocokkan dengan `digest` dari GitHub dan berkasnya menjadi `.apk`. Pemasang tidak pernah terbuka sendiri; berkasnya menunggu sampai pengguna memilih Pasang sekarang, juga tanpa koneksi. `MainActivity.kt` membuka pemasang Android dan menghapus berkas lama setelah versi baru terpasang.
- Unduhan berjalan selama proses ARTA hidup. Kalau Android menghentikannya di latar belakang, unduhan dilanjutkan dari bagian yang tersimpan.
- Versi yang terpasang ditulis di `AppConfig.version`. Saat merilis, ubah bersama `pubspec.yaml`; tes menolak bila berbeda.

## Uang

`int` rupiah dari API. Format dengan `NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0)`. Di web, `int` Dart aman sampai 2^53, jauh di atas kebutuhan.

Tombol mata menyamarkan nominal di satu tempat, `core/format.dart`:

- Nominal pengguna ditulis lewat `formatRupiah` atau `formatCompact`, harga pasar lewat `formatPrice`. Teks bebas dari AI atau pengguna lewat `maskText`.
- Teks yang bisa berisi nominal memakai `AmountText`, bukan `Text`, supaya pembaca layar menyebut "nominal disembunyikan". Label `Semantics` memakai `spoken`.
- Pilihannya ada di `HiddenAmounts` (`core/hidden_amounts.dart`), disimpan di luar SQLite karena harus diketahui sebelum layar pertama tampil. Saat berubah, seluruh pohon widget dibangun ulang tanpa mengganti layar yang terbuka. Provider yang menulis nominal ke dalam teks harus ikut memantaunya.
- Tombolnya `AmountsTab` di `AdaptiveShell`, untuk semua layar kecuali Akun dan harga pasar, ditambah `AmountsEye` di Beranda. Tempatnya disimpan di `FactName.eye`. Di Android, `MainActivity` mengecualikan tempat tab itu dari gestur kembali lewat saluran `app.arta.finance/edge`, supaya tarikan ke tengah tidak dibaca sebagai kembali.
- Layar baru didaftarkan di `test/hidden_amounts_test.dart`; tesnya gagal bila belum, bila layarnya tidak punya tab mata, atau bila nominalnya tertutup tab itu.

## Chat streaming

API mengirim Server-Sent Events lewat `POST`. `EventSource` browser tidak bisa dipakai karena hanya `GET` tanpa header `Authorization`.

Keputusan (F5.0, 2026-12-24): di web, `streamingDioProvider` memakai `StreamingAdapter`, `HttpClientAdapter` kecil di atas paket `http`, yang di web memakai `fetch`. `AuthInterceptor` tetap berlaku. Di Android adapter bawaan Dio sudah mengalir. Permintaan lain tidak berubah.

Diuji pada build rilis WebAssembly di Chrome, dengan server SSE tiruan dari asal lain yang mengirim 10 potongan tiap 300 ms lewat `POST` dengan `Authorization`:

| Klien | Potongan pertama | Hasil |
|---|---|---|
| Dio bawaan | 3.167 ms | semuanya tiba sekaligus di akhir |
| Dio dengan `http` | 3 ms | satu per satu tiap 300 ms |

Pembatalan sampai ke server dalam satu potongan, `401` tetap menjadi `DioException`, dan huruf yang terbelah antarpotongan utuh dengan `utf8.decoder`.

- Tombol berhenti memakai `CancelToken`, yang diteruskan ke `AbortableRequest` hanya sampai jawaban mulai datang; sesudahnya Dio membatalkan alirannya. Memakai keduanya sekaligus memunculkan galat yang tidak bisa ditangkap.
- `receiveTimeout` Dio berlaku di antara dua potongan, sedangkan API boleh menunggu model sampai 90 detik per panggilan. Batas untuk pertanyaan 100 detik. `connectTimeout` tidak berlaku di adapter ini.
- Penolakan seperti `quota_exceeded` tetap JSON, tetapi tiba sebagai aliran, jadi badannya dibaca dulu sebelum menjadi `ApiException`.
- Aliran yang berakhir tanpa `done` dianggap terputus.
- Hanya gelembung yang sedang terisi yang dibangun ulang tiap potongan. Pembaca layar membacakan jawabannya sekali, setelah lengkap.
- Caddy sudah tidak memampatkan `/api/v1/conversations/*/messages`, dan API tidak punya `WriteTimeout`.
- Belum diuji di Safari.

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

Paket grafik: `fl_chart`. Simulator compounding menghitung di server dan tidak disimpan, jadi butuh koneksi. Indikator kesehatan, 50/30/20, 7 Tangga, rencana alokasi, dan ke mana uang pergi disimpan di perangkat saat sinkron, jadi tetap terbaca tanpa koneksi; API yang belum punya `/analysis/health`, `/analysis/benchmark`, `/analysis/ladder`, `/analysis/allocation`, atau `/analysis/spending` tidak menggagalkan sinkron. Notifikasi memakai `flutter_local_notifications`.
