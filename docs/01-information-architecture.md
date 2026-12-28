# Information architecture

## Navigasi

| Lebar layar | Navigasi |
|---|---|
| di bawah 900 px | Pil mengambang di bawah, hanya ikon: **Beranda, Transaksi, Dompet, Rencana, Wawasan, Tanya ARTA**. Tombol **Catat** ada di kepala Transaksi (diminta pengelola 2026-12-24). Akun dibuka dari avatar di Beranda |
| 900 px ke atas | Sidebar yang bisa ditutup menjadi deretan ikon: tombol Catat, keenam menu yang sama, dan Akun |

Nama menu tidak tertulis di pil, tetapi tetap dibacakan pembaca layar dan muncul bila ikonnya ditahan. Semua menu disiapkan sejak F3.0 atas permintaan pengelola (2026-12-24): sejak F5.3 semuanya berisi.

Halaman awal setelah masuk: Beranda. Tanya ARTA adalah tab penuh, bukan tombol melayang. Tidak ada pusat notifikasi di MVP; pengingat (jatuh tempo, cocokkan saldo) tampil di Beranda. Di Android, sakelar pengingat mencatat setiap malam ada di Akun. Menu **Setujui pengguna baru** muncul di Akun hanya bila `/me` menyatakan `is_admin`, dengan jumlah antrean sebagai penanda.

Beranda dibangun bertahap, supaya Akun dan Dompet bisa dibuka di HP sejak awal: avatar di F1.3, daftar dompet di F2.0, lalu lengkap di F2.3. Pertanyaan yang dijawabnya: berapa uang saya, ke mana perginya periode ini, dan apa yang perlu dicek.

## Layar

Endpoint ditulis tanpa awalan `/api/v1`. Tabel ada di [model data](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/04-data-model.md). Arti nomor fase ada di [roadmap](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/10-roadmap.md).

| Area | Layar | Endpoint | Tabel utama | Fase |
|---|---|---|---|---|
| Auth | Masuk, Daftar, Verifikasi email, Menunggu persetujuan, Lupa password, Atur ulang password | `/auth/*` | `users`, `email_tokens` | F1.2 |
| Pengenalan (`/kenalan`) | Enam halaman cara memakai ARTA dengan angka contoh. Muncul sekali per perangkat sebelum Masuk, bisa dilewati, dan bisa dibuka lagi dari Masuk serta Akun, "Cara memakai ARTA" | statis | | F9.0a |
| Akun | Setujui pengguna baru (hanya akun admin) | `/admin/registrations` | `users` | F1.3 |
| Onboarding (`/mulai`) | Sambutan; Tentang Anda (jenis kelamin, tempat dan tanggal lahir, semuanya opsional); Periode (tanggal gajian) | `PATCH /me` | `users` | F2.0 |
| Onboarding | Dompet dan saldo awal | `POST /accounts` | `accounts` | F2.0 |
| Rencana | Dana darurat: keluarga, tanggungan, pekerjaan, basis, dan pengali, saat pertama dibuat | `PATCH /me`, `/goals` | `users`, `goals` | F3.2 |
| Beranda | Total uang, ke mana uang pergi, belum tercatat, perhatian, harga pasar, saldo per dompet | `GET /overview`, `/sync` | `accounts`, `transactions` | F2.3 |
| Beranda | Ke mana uang Anda (`/ke-mana`): per kategori, kecil tetapi sering, belum tercatat, dan tawaran memecah Belanja | `GET /analysis/spending` | `transactions` | F9.0 |
| Beranda | Isi satu kategori (`/ke-mana/:id`), dan memindahkan beberapa sekaligus | `PATCH /transactions/{id}` | `transactions` | F9.0 |
| Beranda | Grafik harga (`/harga/dolar`, `/harga/emas`, `/harga/bitcoin`): hari, minggu, bulan, 1 tahun, 5 tahun. Hanya saat online | `GET /market/history` | tidak disimpan | setelah F5.1 |
| Catat | Lembar Pemasukan, Pengeluaran, Transfer | `POST /transactions` | `transactions` | F2.1 |
| Transaksi | Daftar dan filter; Detail dan ubah | `/transactions` | `transactions` | F2.1 |
| Dompet | Daftar; Detail; Tambah dan ubah | `/accounts` | `accounts` | F2.0 |
| Dompet | Cocokkan saldo | `POST /accounts/{id}/reconcile` | `reconciliations`, `transactions` | F2.2 |
| Dompet | Utang | `/accounts` (`role=debt`) | `accounts` | F2.0 |
| Rencana | Kalender: jatuh tempo dan tenggat tujuan per hari | `GET /recurring/calendar` | `recurring`, `goals` | F5.4 |
| Rencana | Berulang: daftar, form, jatuh tempo | `/recurring` | `recurring` | F3.0 |
| Rencana | Anggaran: daftar, form, detail | `/budgets` | `budgets` | F3.1 |
| Rencana, Beranda | Jeda beli: daftar, form, pembanding, dan keputusan. Yang waktunya habis juga ditanyakan di Beranda | `/wishes`, `GET /overview` | `wishes` | F9.1 |
| Catat, Rencana, Tanya | Sisihkan dulu: lembar setelah gaji tercatat, sekali per periode | `GET /analysis/allocation`, `/transactions`, `/accounts` | `transactions`, `accounts` | F9.2 |
| Beranda dan semua layar bernominal | Tombol mata di kartu Total uang dan tab mata di tepi kanan yang bisa dikeluarkan menjadi tombol melayang: menyamarkan nominal di seluruh aplikasi | tidak ada, disimpan di perangkat | | F9.3 |
| Rencana | Tujuan: daftar berurut prioritas, form, detail, kontribusi, arsip | `/goals`, `/goal-entries` | `goals`, `goal_entries` | F3.2 |
| Wawasan | Kesehatan (4 indikator) | `GET /analysis/health` | `transactions`, `accounts` | F4.0 |
| Wawasan | 50/30/20 (`/wawasan/50-30-20`) | `GET /analysis/benchmark` | `transactions` | F4.1 |
| Wawasan | 7 Tangga (`/wawasan/7-tangga`) | `GET /analysis/ladder` | `accounts`, `goals`, `users` | F4.2 |
| Wawasan | Rencana alokasi (`/wawasan/rencana-alokasi`) | `GET /analysis/allocation` | `transactions`, `recurring`, `accounts`, `goals` | F4.3 |
| Wawasan | Simulator compounding (`/wawasan/simulator`) | `POST /analysis/compounding` | tidak disimpan | F4.4 |
| Wawasan | Insight per minggu, bulan, tahun, dan tanggal pilihan: daftar dan detail (ditulis AI) | `/insights` | `insights` | F5.3 |
| Tanya | Persetujuan AI, sebelum pertama dipakai | `PUT /me/ai-consent` | `users` | F5.0 |
| Tanya (`/tanya`) | Tulis pertanyaan, contoh pertanyaan, daftar percakapan | `GET /conversations` | `conversations` | F5.1 |
| Tanya | Percakapan (`/tanya/:id`): jawaban mengalir, berhenti, coba lagi, ganti nama, hapus, sumber jawaban yang bisa diketuk (F5.2), dan draf transaksi (F7.0) | `/conversations/{id}/messages`, `PATCH`, `DELETE /conversations/{id}` | `messages` | F5.1 |
| Akun | Profil (nama, jenis kelamin, tempat dan tanggal lahir) dan periode | `GET`, `PATCH /me` | `users` | F2.0 |
| Akun | ARTA Maxxing (`/akun/maxxing`): data yang sudah dan belum terisi, alasan mengisinya, dan jalan ke formulirnya | `/sync`, `PATCH /me` | `users`, `accounts`, `recurring`, `goals` | F9.0a |
| Akun | Kategori | `/categories` | `categories` | F2.0 |
| Akun | Perangkat (sesi) | `/auth/sessions` | `refresh_tokens` | F2.4 |
| Akun | Unduh data; Hapus akun (tidak untuk admin) | `GET /me/export`, `DELETE /me` | semua | F2.4 |
| Akun | Cek pembaruan, dengan unduhan yang bisa dijeda di Android | rilis GitHub (Android), `version.json` (web) | | F3.0 |
| Akun | Traktir kopi: halaman Saweria di dalam lembar (Android) atau jendela kecil (web) | `AppConfig.support` | | diminta 2026-12-24 |
| Akun | Kebijakan privasi, juga dari Daftar dan tanpa masuk | statis | | F2.4 |
| Akun | Tentang dan kredit (lembar): disclaimer, atribusi 7 Tangga, kredit Figtree, lisensi | statis | | F4.2 |
| Akun | Privasi dan AI (`/akun/ai`): isi persetujuan, setujui, cabut | `PUT /me/ai-consent` | `users` | F5.0 |

Aturan navigasi: aksi utama mudah ditemukan; kembali ke konteks sebelumnya; halaman detail menyebut periodenya; fitur yang belum ada tidak ditampilkan.
