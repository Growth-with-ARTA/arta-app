# ADR 0005: Offline-first dengan SQLite

Status: diterima, 2026-12-24. Menggantikan [ADR 0003](0003-online-dulu.md). Dibangun di F2.0.

## Konteks

Pencatatan sering dilakukan saat sinyal jelek. Aplikasi harus tetap bisa dibuka dan mencatat.

## Keputusan

- SQLite di perangkat lewat paket `drift`, karena mendukung Android dan web (web memakai `sqlite3.wasm` dan web worker).
- Sesi yang sudah ada bisa membuka data lokal tanpa koneksi. Gagal memperbarui token karena jaringan bukan alasan untuk mengeluarkan pengguna.
- Layar membaca dari SQLite. Repository menyegarkan isinya dari API saat ada koneksi.
- Perubahan ditulis ke antrean kirim (outbox) di SQLite, lalu dikirim berurutan. Layar menampilkan data server dengan outbox di atasnya, jadi data server tidak pernah tercampur dengan yang belum diterima. Aturan server ada di [ADR 0009 API](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/adr/0009-offline-first-sinkronisasi.md).
- Setelah satu kiriman berhasil, `version` baru dari server dipakai oleh antrean berikutnya untuk baris yang sama.
- Cocokkan saldo butuh koneksi dan outbox yang sudah kosong.
- Aplikasi tetap tidak menghitung aturan keuangan. Saldo dan ringkasan yang tampil adalah angka server terakhir, dengan waktunya. Transaksi yang belum terkirim diberi tanda "menunggu sinkron". Dompet baru yang belum dikenal server menampilkan saldo awal yang diketik.
- Basis data dipisah per akun. Saat keluar dengan outbox yang belum kosong, aplikasi memperingatkan; setelah dikonfirmasi, data lokal dihapus. Sesi yang berakhir sendiri (kedaluwarsa atau dicabut) **tidak** menghapus outbox; isinya ditahan sampai akun yang sama masuk lagi.
- Token tidak disimpan di SQLite.

## Konsekuensi

- Saldo tidak bergerak sebelum transaksi terkirim.
- Data keuangan tersimpan di perangkat tanpa enkripsi tambahan ([risiko](https://github.com/Growth-with-ARTA/arta-api/blob/main/docs/07-security-privacy.md#risiko-yang-diterima-untuk-mvp)).
- Skema lokal butuh migrasi sendiri.
- Diverifikasi di F2.0 pada Chrome dan Edge: dengan header isolasi drift memakai OPFS, tanpa itu IndexedDB lewat shared worker. Di keduanya data bertahan dan dua tab saling melihat perubahan. Safari belum diuji.
