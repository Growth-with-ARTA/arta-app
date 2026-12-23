# Rilis

## Android

`applicationId`: `app.arta.finance`.

Buat keystore sekali, **di luar repo**, dan simpan cadangannya. Kalau hilang, aplikasi yang sudah terpasang tidak bisa diperbarui.

```powershell
New-Item -ItemType Directory -Force "$HOME\arta-release"
```

```powershell
keytool -genkeypair -v -keystore "$HOME\arta-release\arta-release.jks" -alias arta -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=ARTA, O=ARTA, C=ID"
```

`keytool` ada di JDK bawaan Android Studio. `-dname` penting: isinya tertanam di sertifikat setiap APK dan bisa dibaca siapa pun, jadi jangan diisi nama pribadi.

Isi `android/key.properties` (masuk `.gitignore`), lalu:

```powershell
flutter build apk --release --target-platform android-arm64 --dart-define=APP_ENV=production --dart-define=API_BASE_URL=https://arta.191.222.34.92.sslip.io/api/v1
```

Perintah itu untuk mencoba di HP sendiri. **Rilis untuk orang lain dibuat GitHub Actions** saat tag `v*` didorong: workflow membangun APK, menandatanganinya, dan membuat GitHub Release dengan `GITHUB_TOKEN`, sehingga pembuat rilis tampil sebagai `github-actions`, bukan akun pribadi. Jangan membuat rilis dengan tangan atau lewat `gh` dari akun pribadi.

Secret repo yang dibutuhkan: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD`. Naikkan `version` di `pubspec.yaml` setiap rilis. Pemasang harus mengizinkan instalasi dari sumber tersebut.

## Web (Cloudflare Pages)

```powershell
flutter build web --release --no-web-resources-cdn --dart-define=APP_ENV=production --dart-define=API_BASE_URL=https://arta.191.222.34.92.sslip.io/api/v1 --output build/pages
```

```powershell
npx wrangler pages deploy build/pages --project-name arta-finance --branch main
```

`arta-finance` hanya usulan nama; cek ketersediaannya. Setelah deploy pertama, tambahkan alamat `pages.dev`-nya ke `WEB_ORIGINS` dan `WEB_BASE_URL` di API. Tautan verifikasi email mengarah ke sana.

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
