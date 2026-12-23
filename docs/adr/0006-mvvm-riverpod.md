# ADR 0006: MVVM dengan Riverpod

Status: diterima, 2026-12-24. Melengkapi [ADR 0002](0002-state-dan-jaringan.md).

## Keputusan

| Lapisan | Folder | Isi |
|---|---|---|
| View | `features/<fitur>/ui` | widget; hanya menampilkan state dan meneruskan aksi |
| ViewModel | `features/<fitur>/state` | `Notifier` atau `AsyncNotifier` Riverpod; state layar dan aksinya |
| Model | `features/<fitur>/data` | model dan repository; repository satu-satunya yang memanggil API dan SQLite |

Arah ketergantungan: View → ViewModel → Repository. View tidak memakai Dio atau database.

## Konsekuensi

ViewModel bisa diuji dengan repository atau adapter HTTP palsu lewat `ProviderScope` overrides.
