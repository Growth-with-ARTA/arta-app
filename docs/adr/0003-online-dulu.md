# ADR 0003: Online dulu

Status: diterima, 2026-12-23

## Konteks

Pencatatan manual kadang dilakukan saat sinyal jelek. Sinkronisasi offline penuh menambah banyak kerumitan, terutama untuk saldo.

## Keputusan

MVP butuh koneksi untuk menyimpan. Aplikasi membuat UUID transaksi sendiri dan server idempoten, sehingga mengirim ulang aman. Form tidak dikosongkan bila penyimpanan gagal.

## Konsekuensi

Tanpa koneksi belum bisa mencatat. Antrean offline bisa ditambahkan nanti tanpa mengubah kontrak API.
