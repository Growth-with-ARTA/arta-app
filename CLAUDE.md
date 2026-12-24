# Panduan untuk agen AI (arta-app)

Baca [HANDOFF.md](HANDOFF.md), lalu [docs/README.md](docs/README.md). Untuk melanjutkan pekerjaan, ikuti [cara melanjutkan](https://github.com/Growth-with-ARTA/arta-api/blob/main/HANDOFF.md#cara-melanjutkan). Produk, rumus, dan kontrak API ada di [arta-api/docs](https://github.com/Growth-with-ARTA/arta-api/tree/main/docs); jangan disalin ke sini.

## Aturan

- Identitas publik adalah **ARTA**. Jangan menulis nama pribadi, username, atau email pribadi di kode, dokumen, teks aplikasi, email, metadata rilis, atau pesan commit.
- Jangan mengedit file atau menggabungkan PR lewat situs GitHub: commit-nya tercatat atas nama akun pribadi. Gabungkan di lokal, lalu push.
- Author dan committer git adalah `ARTA <noreply@arta.invalid>`. Setel di setiap clone sebelum commit pertama: `git config user.name ARTA` dan `git config user.email noreply@arta.invalid`.
- Repo ini **publik**. Tidak ada keystore, `key.properties`, token, atau data keuangan nyata. Contoh memakai data fiktif.
- **Dev server selalu web** (`flutter run -d web-server`, port 8081). Jangan menyalakan emulator, simulator, atau virtual device.
- Tampilan mengikuti [docs/03-design-guidelines.md](docs/03-design-guidelines.md): hitam dan netral, panel kaca tanpa cahaya berwarna, satu tombol putih per kartu, Laws of UX, logo gunungan, Figtree (kredit tetap dicantumkan), animasi juicy yang menghormati kurangi gerakan, responsif.
- MVVM dengan Riverpod ([ADR 0006](docs/adr/0006-mvvm-riverpod.md)); offline-first dengan SQLite ([ADR 0005](docs/adr/0005-offline-first-sqlite.md)).
- Kontrak API dibaca dari Swagger (`/docs` pada API). Endpoint yang tidak ada di sana belum ada.
- Aplikasi tidak menghitung aturan keuangan. Angka berasal dari API.
- Nilai uang adalah `int` rupiah; format hanya saat ditampilkan.
- Antarmuka berbahasa Indonesia, tanpa nada menghakimi.
- Setiap layar punya state loading, kosong, error, dan sukses.
- Kontrol interaktif punya label semantik; di web semantik diaktifkan saat start.
- Sebelum menyatakan selesai: `flutter analyze` dan `flutter test`.
