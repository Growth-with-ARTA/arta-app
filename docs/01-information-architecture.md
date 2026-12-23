# Information architecture

## Navigasi

| Lebar layar | Navigasi |
|---|---|
| di bawah 900 px | Pil kaca mengambang di bawah: **Beranda, Transaksi, Rencana, Wawasan, Tanya**. Tombol **Catat** mengambang di atas tab. Dompet dibuka dari Beranda, Pengaturan dari avatar |
| 900 px ke atas | Sidebar: Beranda, Transaksi, Dompet, Rencana, Wawasan, Tanya ARTA, Pengaturan. Tombol Catat di atas |

Halaman awal setelah masuk: Beranda. Tanya ARTA adalah tab penuh, bukan tombol melayang. Tidak ada pusat notifikasi di MVP; pengingat (jatuh tempo, cocokkan saldo) tampil di Beranda. Menu **Persetujuan pendaftaran** muncul di Pengaturan hanya bila `/me` menyatakan `is_admin`, dengan jumlah antrean sebagai penanda.

Beranda dibangun bertahap, supaya Pengaturan dan Dompet bisa dibuka di HP sejak awal: avatar di F1.3, daftar dompet di F2.0, lalu lengkap di F2.3.

## Layar

Endpoint ditulis tanpa awalan `/api/v1`. Tabel ada di [model data](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/04-data-model.md). Arti nomor fase ada di [roadmap](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/10-roadmap.md).

| Area | Layar | Endpoint | Tabel utama | Fase |
|---|---|---|---|---|
| Auth | Masuk, Daftar, Verifikasi email, Menunggu persetujuan, Lupa password, Atur ulang password | `/auth/*` | `users`, `email_tokens` | F1.2 |
| Pengaturan | Persetujuan pendaftaran (hanya akun admin) | `/admin/registrations` | `users` | F1.3 |
| Onboarding | Sambutan; Periode (tanggal gajian) | `PATCH /me` | `users` | F2.0 |
| Onboarding | Dompet dan saldo awal | `POST /accounts` | `accounts` | F2.0 |
| Onboarding | Status keluarga dan dana darurat | `PATCH /me` | `users` | F3.2 |
| Onboarding | Persetujuan AI | `PUT /me/ai-consent` | `users` | F5.0 |
| Beranda | Ringkasan, saldo per dompet, belum tercatat, perhatian | `GET /overview` | `accounts`, `transactions` | F2.3 |
| Catat | Lembar Pemasukan, Pengeluaran, Transfer | `POST /transactions` | `transactions` | F2.1 |
| Transaksi | Daftar dan filter; Detail dan ubah | `/transactions` | `transactions` | F2.1 |
| Dompet | Daftar; Detail; Tambah dan ubah | `/accounts` | `accounts` | F2.0 |
| Dompet | Cocokkan saldo | `POST /accounts/{id}/reconcile` | `reconciliations`, `transactions` | F2.2 |
| Dompet | Utang | `/accounts` (`role=debt`) | `accounts` | F2.0 |
| Rencana | Berulang: daftar, form, jatuh tempo | `/recurring` | `recurring_rules` | F3.0 |
| Rencana | Anggaran: daftar, form, detail | `/budgets` | `budgets` | F3.1 |
| Rencana | Tujuan: daftar berurut prioritas, form, detail, kontribusi | `/goals` | `goals`, `goal_entries` | F3.2 |
| Wawasan | Kesehatan (4 indikator) | `GET /analysis/health` | `transactions`, `accounts` | F4.0 |
| Wawasan | 50/30/20 | `GET /analysis/benchmark` | `transactions` | F4.1 |
| Wawasan | 7 Tangga | `GET /analysis/ladder` | `accounts`, `goals`, `users` | F4.2 |
| Wawasan | Rencana alokasi | `GET /analysis/allocation` | `transactions`, `goals` | F4.3 |
| Wawasan | Simulator compounding | `POST /analysis/compounding` | tidak disimpan | F4.4 |
| Wawasan | Insight AI: daftar dan detail | `/insights` | `insights` | F5.3 |
| Tanya | Daftar percakapan; Percakapan | `/conversations` | `conversations`, `messages` | F5.1 |
| Pengaturan | Profil dan periode | `GET`, `PATCH /me` | `users` | F2.0 |
| Pengaturan | Kategori | `/categories` | `categories` | F2.0 |
| Pengaturan | Sesi | `/auth/sessions` | `refresh_tokens` | F2.4 |
| Pengaturan | Ekspor data; Hapus akun | `GET /me/export`, `DELETE /me` | semua | F2.4 |
| Pengaturan | Kebijakan privasi | statis | | F2.4 |
| Pengaturan | Tentang: kredit Figtree (sementara di Beranda sejak F1.1), atribusi 7 Tangga, disclaimer | statis | | F4.2 |
| Pengaturan | Privasi dan AI | `PUT /me/ai-consent` | `users` | F5.0 |

Aturan navigasi: aksi utama mudah ditemukan; kembali ke konteks sebelumnya; halaman detail menyebut periodenya; fitur yang belum ada tidak ditampilkan.
