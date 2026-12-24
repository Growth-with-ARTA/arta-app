import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../api/auth_interceptor.dart';
import '../api/streaming_adapter.dart';
import 'auth_repository.dart';
import 'token_store.dart';

enum SessionStatus { loading, signedOut, signedIn }

class SessionState {
  const SessionState(this.status, {this.userId, this.user, this.notice});

  final SessionStatus status;

  /// Known without a connection too, except right after updating from 0.1.
  final String? userId;

  /// Null after starting without a connection: the account is known only once
  /// the server has answered.
  final User? user;

  /// Why the session ended, for the sign-in screen.
  final String? notice;
}

final sessionProvider = NotifierProvider<SessionViewModel, SessionState>(
  SessionViewModel.new,
);

/// For every endpoint that needs an account: adds the access token and renews
/// it when the server says it expired.
final authorizedDioProvider = Provider<Dio>(
  (ref) => _authorized(ref, ref.watch(dioProvider).httpClientAdapter),
);

/// Like [authorizedDioProvider], for an answer that arrives piece by piece.
final streamingDioProvider = Provider<Dio>((ref) {
  if (!kIsWeb) return ref.watch(authorizedDioProvider);
  final adapter = StreamingAdapter();
  ref.onDispose(adapter.close);
  return _authorized(ref, adapter);
});

Dio _authorized(Ref ref, HttpClientAdapter adapter) {
  final session = ref.watch(sessionProvider.notifier);
  final dio = Dio(ref.watch(dioProvider).options)..httpClientAdapter = adapter;
  dio.interceptors.add(
    AuthInterceptor(
      dio,
      accessToken: () => session.accessToken,
      userId: () => ref.read(sessionProvider).userId,
      refresh: session.refresh,
    ),
  );
  return dio;
}

class SessionViewModel extends Notifier<SessionState> {
  String? _accessToken;
  Future<void>? _refreshing;

  /// Goes up when the account changes, so that a refresh that was still on its
  /// way cannot bring the old session back.
  int _generation = 0;

  /// Only in memory; the refresh token is what survives a restart.
  String? get accessToken => _accessToken;

  AuthRepository get _repository => ref.read(authRepositoryProvider);
  TokenStore get _store => ref.read(tokenStoreProvider);

  @override
  SessionState build() {
    unawaited(_restore());
    return const SessionState(SessionStatus.loading);
  }

  Future<void> _restore() async {
    final token = await _store.read();
    final userId = await _store.readUserId();
    if (!ref.mounted) return;
    if (token == null) {
      state = const SessionState(SessionStatus.signedOut);
      return;
    }
    // Signed in without waiting for the server, so ARTA also opens offline.
    state = SessionState(SessionStatus.signedIn, userId: userId);
    await check();
  }

  /// Asks the server whether the session still exists. Being offline is fine.
  Future<void> check() async {
    if (state.status != SessionStatus.signedIn) return;
    try {
      await refresh();
    } on ApiException {
      // refresh() has already ended a session that the server refused.
    }
  }

  /// After a password reset, which may have ended this very session. The screen
  /// says so itself, so the sign-in screen needs no notice.
  Future<void> checkAfterReset() async {
    await check();
    if (ref.mounted && state.status == SessionStatus.signedOut) {
      state = const SessionState(SessionStatus.signedOut);
    }
  }

  Future<void> login(String email, String password) async {
    final session = await _repository.login(email, password);
    _generation++;
    await _keep(session);
  }

  Future<void> logout() async {
    final token = await _store.read();
    await _end();
    if (token == null) return;
    try {
      await _repository.logout(token);
    } on ApiException {
      // Signing out has to work without a connection too.
    }
  }

  /// Catches up with the other tabs of this browser, which share the token: one
  /// may have signed out, or in as someone else.
  Future<void> followOtherTabs() async {
    if (state.status != SessionStatus.signedIn) return;
    final generation = _generation;
    final token = await _store.read();
    final userId = await _store.readUserId();
    if (generation != _generation) return;
    if (token == null) {
      await _end();
    } else if (userId != null && userId != state.userId) {
      await refresh();
    }
  }

  /// Renews the access token. Callers at the same time share one request,
  /// because a refresh token works only once.
  Future<void> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<void> _refresh() async {
    final generation = _generation;
    for (var attempt = 1; ; attempt++) {
      final token = await _store.read();
      if (token == null) {
        // Already signed out: a late request must not wipe the reason.
        if (generation == _generation &&
            state.status != SessionStatus.signedOut) {
          await _end();
        }
        throw const ApiException('invalid_session', 'Silakan masuk lagi.');
      }
      try {
        final session = await _repository.refresh(token);
        if (generation != _generation) {
          throw const ApiException('invalid_session', 'Silakan masuk lagi.');
        }
        return await _keep(session);
      } on ApiException catch (error) {
        if (generation != _generation) rethrow;
        // Another tab may have just used this token and stored the next one.
        final conflict = error.code == 'refresh_conflict';
        if (conflict) await Future<void>.delayed(_conflictPause);
        final replaced =
            error.code == 'invalid_session' && await _store.read() != token;
        if ((conflict || replaced) && attempt < 3) continue;
        if (error.code == 'invalid_session') await _end(error.message);
        rethrow;
      }
    }
  }

  static const _conflictPause = Duration(milliseconds: 400);

  Future<void> _keep(Session session) async {
    await _store.write(session.refreshToken, userId: session.user.id);
    _accessToken = session.accessToken;
    if (ref.mounted) {
      state = SessionState(
        SessionStatus.signedIn,
        userId: session.user.id,
        user: session.user,
      );
    }
  }

  Future<void> _end([String? notice]) async {
    _generation++;
    _accessToken = null;
    await _store.clear();
    if (ref.mounted) {
      state = SessionState(SessionStatus.signedOut, notice: notice);
    }
  }
}
