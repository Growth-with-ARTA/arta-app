# Panduan untuk agen AI (arta-app)

Baca [HANDOFF.md](HANDOFF.md), lalu [docs/README.md](docs/README.md). Untuk melanjutkan pekerjaan, ikuti [cara melanjutkan](https://github.com/Growth-with-ARTA/arta-api/blob/main/HANDOFF.md#cara-melanjutkan). Produk, rumus, dan kontrak API ada di [arta-api/docs](https://github.com/Growth-with-ARTA/arta-api/tree/main/docs); jangan disalin ke sini.

## Aturan

- Identitas publik adalah **ARTA**. Jangan menulis nama pribadi, username, atau email pribadi di kode, dokumen, teks aplikasi, email, metadata rilis, atau pesan commit.
- Jangan mengedit file atau menggabungkan PR lewat situs GitHub: commit-nya tercatat atas nama akun pribadi. Gabungkan di lokal, lalu push.
- Author dan committer git adalah `ARTA <noreply@arta.invalid>`. Setel di setiap clone sebelum commit pertama: `git config user.name ARTA` dan `git config user.email noreply@arta.invalid`.
- Repo ini **publik**. Tidak ada keystore, `key.properties`, token, atau data keuangan nyata. Contoh memakai data fiktif.
- Aplikasi tidak menghitung aturan keuangan. Angka berasal dari API.
- Nilai uang adalah `int` rupiah; format hanya saat ditampilkan.
- Antarmuka berbahasa Indonesia, tanpa nada menghakimi.
- Setiap layar punya state loading, kosong, error, dan sukses.
- Kontrol interaktif punya label semantik; di web semantik diaktifkan saat start.
- Sebelum menyatakan selesai: `flutter analyze` dan `flutter test`.
