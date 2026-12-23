# ADR 0002: Riverpod, go_router, Dio

Status: diterima, 2026-12-23

## Keputusan

Riverpod untuk state, go_router untuk navigasi, Dio untuk HTTP, `flutter_secure_storage` untuk token.

## Alasan

Pola dan jebakannya sudah dikenal.

## Konsekuensi

Streaming di web butuh klien tambahan berbasis `fetch` ([arsitektur](../04-app-architecture.md#chat-streaming)).
