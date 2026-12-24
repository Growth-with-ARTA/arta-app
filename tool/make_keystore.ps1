# Membuat kunci rilis Android sekali untuk selamanya, lalu mengisi ketiga
# secret GitHub yang dipakai .github/workflows/release.yml. Dijalankan
# pengelola; password dibuat acak dan tidak ditampilkan. Bila kuncinya sudah
# ada, kunci itu dipakai lagi dan hanya secret yang diisi ulang.
param(
  [string]$Folder = "$HOME\arta-release",
  # Hanya membuat kunci, tanpa mengisi secret di GitHub.
  [switch]$SkipSecrets
)
$ErrorActionPreference = 'Stop'
$repo = 'Growth-with-ARTA/arta-app'
$keystore = Join-Path $Folder 'arta-release.jks'
$passwordFile = Join-Path $Folder 'password.txt'
$envFile = Join-Path $Folder 'secrets.env'

$keytool = (Get-Command keytool -ErrorAction SilentlyContinue).Source
if (-not $keytool) { $keytool = "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe" }
if (-not (Test-Path $keytool)) { throw 'keytool tidak ditemukan. Pasang Android Studio dulu.' }
gh auth status | Out-Null
if ($LASTEXITCODE) { throw 'Masuk dulu dengan: gh auth login' }

New-Item -ItemType Directory -Force $Folder | Out-Null
if (Test-Path $keystore) {
  if (-not (Test-Path $passwordFile)) { throw "$keystore ada tetapi password.txt tidak. Pulihkan dari cadangan; jangan membuat kunci baru." }
  $password = [IO.File]::ReadAllText($passwordFile).Trim()
}
else {
  $bytes = New-Object byte[] 24
  [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
  $password = -join ($bytes | ForEach-Object { $_.ToString('x2') })
  [IO.File]::WriteAllText($passwordFile, $password)
}

try {
  $env:ARTA_KEYSTORE_PASSWORD = $password
  if (-not (Test-Path $keystore)) {
    & $keytool -genkeypair -keystore $keystore -storetype PKCS12 -alias arta -keyalg RSA -keysize 4096 -validity 10000 -dname 'CN=ARTA, O=ARTA, C=ID' -storepass:env ARTA_KEYSTORE_PASSWORD
    if ($LASTEXITCODE) { throw 'keytool gagal.' }
  }
  & $keytool -list -keystore $keystore -alias arta -storepass:env ARTA_KEYSTORE_PASSWORD | Out-Null
  if ($LASTEXITCODE) { throw 'Password tidak cocok dengan kuncinya.' }
  if (-not $SkipSecrets) {
    $encoded = [Convert]::ToBase64String([IO.File]::ReadAllBytes($keystore))
    [IO.File]::WriteAllText($envFile, "ANDROID_KEYSTORE_BASE64=$encoded`nANDROID_KEYSTORE_PASSWORD=$password`nANDROID_KEY_PASSWORD=$password`n")
    gh secret set --repo $repo --env-file $envFile
    if ($LASTEXITCODE) { throw 'Secret belum terisi. Jalankan skrip ini lagi; kuncinya tidak dibuat ulang.' }
  }
}
finally {
  Remove-Item Env:ARTA_KEYSTORE_PASSWORD -ErrorAction SilentlyContinue
  if (Test-Path $envFile) { Remove-Item $envFile }
}
Write-Output "Selesai. Salin folder $Folder ke tempat cadangan di luar laptop ini sekarang juga."
