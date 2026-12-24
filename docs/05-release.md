# Rilis

## Android

`applicationId`: `app.arta.finance`.

Kunci rilis dibuat sekali, **di luar repo**, dan harus punya cadangan. Kalau hilang, aplikasi yang sudah terpasang tidak bisa diperbarui. Dijalankan pengelola dari folder proyek:

```powershell
powershell -ExecutionPolicy Bypass -File tool\make_keystore.ps1
```

[Skrip itu](../tool/make_keystore.ps1) membuat kunci dan password acak di `$HOME\arta-release`, lalu mengisi ketiga secret GitHub. Aman dijalankan ulang: kunci yang sudah ada tidak diganti. Setelah itu salin folder `arta-release` ke luar laptop.

Cara manualnya:

```powershell
New-Item -ItemType Directory -Force "$HOME\arta-release"
```

```powershell
keytool -genkeypair -v -keystore "$HOME\arta-release\arta-release.jks" -alias arta -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=ARTA, O=ARTA, C=ID"
```

`keytool` ada di JDK bawaan Android Studio. `-dname` penting: isinya tertanam di sertifikat setiap APK dan bisa dibaca siapa pun, jadi jangan diisi nama pribadi.

Format bawaan `keytool` (PKCS12) memakai satu password untuk keystore dan kuncinya, jadi `storePassword` dan `keyPassword` di bawah, begitu juga kedua secret password, berisi nilai yang sama.

Isi `android/key.properties` (masuk `.gitignore`):

```properties
storeFile=C:/lokasi/arta-release/arta-release.jks
storePassword=...
keyAlias=arta
keyPassword=...
```

Lalu, untuk mencoba di HP sendiri:

```powershell
flutter build apk --release --target-platform android-arm64 --dart-define=APP_ENV=production --dart-define=API_BASE_URL=https://arta.191.222.34.92.sslip.io/api/v1
```

Tanpa `key.properties`, APK yang dihasilkan tidak bertanda tangan dan tidak bisa dipasang. Itu disengaja: aplikasi yang ditandatangani kunci debug tidak bisa diperbarui dengan kunci asli.

**Rilis untuk orang lain dibuat GitHub Actions** (`.github/workflows/release.yml`) saat tag `v*` didorong. Workflow memeriksa secret dan versi, menjalankan tes, membangun dan menandatangani APK, lalu membuat GitHub Release dengan `GITHUB_TOKEN`, sehingga pembuat rilis tampil sebagai `github-actions`, bukan akun pribadi. Jangan membuat rilis dengan tangan atau lewat `gh` dari akun pribadi.

Secret repo yang dibutuhkan, diisi sendiri oleh pengelola: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD`. Perintah ini menyalin isi pertama ke clipboard:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\arta-release\arta-release.jks")) | Set-Clipboard
```

Naikkan `version` di `pubspec.yaml` setiap rilis, termasuk angka setelah `+`; tag harus sama (`version: 0.1.0+1` berarti tag `v0.1.0`). Pemasang harus mengizinkan instalasi dari sumber tersebut.

## Web (Cloudflare Pages)

```powershell
flutter build web --release --no-web-resources-cdn --dart-define=APP_ENV=production --dart-define=API_BASE_URL=https://arta.191.222.34.92.sslip.io/api/v1 --output build/pages
```

```powershell
npx wrangler pages deploy build/pages --project-name growth-with-arta --branch main
```

Alamatnya `https://growth-with-arta.pages.dev`, sama dengan `WEB_ORIGINS` dan `WEB_BASE_URL` di API; tautan verifikasi email mengarah ke sana.

> **Jangan memakai `wrangler deploy` atau alamat `workers.dev`.** Alamat itu memuat nama akun pribadi. Wrangler versi baru mengalihkan `pages project create` ke Workers kecuali diberi `--force`; proyek yang sudah ada tidak terpengaruh.

`--no-web-resources-cdn` membuat CanvasKit disajikan dari Pages sendiri, bukan dari CDN Google.

## iOS

Tidak ada aplikasi native. Kirim alamat web ke pengguna iOS:

1. Buka di **Safari**.
2. Ketuk **Bagikan**.
3. Pilih **Tambahkan ke Layar Utama**.

## Daftar periksa rilis

- [ ] `flutter analyze` dan `flutter test` bersih.
- [ ] Versi API yang dibutuhkan sudah terpasang.
- [ ] Dicoba di HP Android, Chrome desktop, Safari iOS.
- [ ] Catatan rilis ditulis, `HANDOFF.md` diperbarui.
- [ ] Build web dari laptop tidak memuat nama pengguna Windows (build Flutter bisa menyimpan path lokal). APK rilis dibuat di CI, jadi path-nya netral.

Pemeriksaan path, dijalankan dari folder proyek setelah build web. Tidak boleh ada hasil:

```powershell
Get-ChildItem -Recurse -File build\pages | Select-String -SimpleMatch -List $env:USERNAME | Select-Object Path
```

Kalau ada hasil, build dari folder netral.
