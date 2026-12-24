import 'dart:async';

import 'package:arta/core/api/api_client.dart';
import 'package:arta/core/api/api_exception.dart';
import 'package:arta/features/auth/data/token_store.dart';
import 'package:arta/features/auth/state/session_view_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

final _expired = failure(401, 'invalid_session', 'Sesi Anda berakhir.');

/// Starts the session layer and waits until the stored token was looked at.
Future<ProviderContainer> _start(FakeApi api, MemoryTokenStore store) async {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      dioProvider.overrideWithValue(fakeDio(api)),
      tokenStoreProvider.overrideWithValue(store),
    ],
  );
  addTearDown(container.dispose);
  container.listen(sessionProvider, (_, _) {});
  await pumpEventQueue();
  return container;
}

SessionState _state(ProviderContainer c) => c.read(sessionProvider);

void main() {
  test('no stored token means signed out', () async {
    final api = FakeApi({});
    final container = await _start(api, MemoryTokenStore());
    expect(_state(container).status, SessionStatus.signedOut);
    expect(api.requests, isEmpty);
  });

  test('restores a session and stores the rotated token', () async {
    final store = MemoryTokenStore('refresh-0');
    final container = await _start(
      FakeApi({
        'refresh': [session(1)],
      }),
      store,
    );
    expect(_state(container).status, SessionStatus.signedIn);
    expect(_state(container).user?.displayName, 'Budi');
    expect(store.token, 'refresh-1');
  });

  test('a lost connection never signs anyone out', () async {
    final store = MemoryTokenStore('refresh-0');
    final container = await _start(
      FakeApi({
        'refresh': [offline],
      }),
      store,
    );
    expect(_state(container).status, SessionStatus.signedIn);
    expect(store.token, 'refresh-0');
  });

  test('a refused session ends with the reason', () async {
    final store = MemoryTokenStore('refresh-0');
    final container = await _start(
      FakeApi({
        'refresh': [_expired],
      }),
      store,
    );
    expect(_state(container).status, SessionStatus.signedOut);
    expect(_state(container).notice, 'Sesi Anda berakhir.');
    expect(store.token, isNull);
  });

  for (final (name, refusal) in [
    ('conflict', failure(409, 'refresh_conflict', 'Coba lagi.')),
    ('refusal', _expired),
  ]) {
    test('takes over the token of another tab after a $name', () async {
      final store = MemoryTokenStore('refresh-0');
      final api = FakeApi({
        'refresh': [refusal, session(2)],
      });
      api.before = (request) async {
        if (api.to('refresh').length == 1) store.token = 'from-other-tab';
      };
      final container = await _start(api, store);
      // Until it is there, not for a fixed time: a busy computer is slow.
      for (var i = 0; i < 100 && store.token != 'refresh-2'; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(_state(container).status, SessionStatus.signedIn);
      expect(api.to('refresh').last.data, {'refresh_token': 'from-other-tab'});
      expect(store.token, 'refresh-2');
    });
  }

  test('requests that expire together renew the session once', () async {
    final api = FakeApi({
      'refresh': [session(1), session(2)],
      'me': [
        failure(401, 'unauthorized', ''),
        failure(401, 'unauthorized', ''),
        (200, profile()),
      ],
    });
    final container = await _start(api, MemoryTokenStore('refresh-0'));
    final dio = container.read(authorizedDioProvider);

    final answers = await Future.wait([
      dio.get<Object?>('/me'),
      dio.get<Object?>('/me'),
    ]);
    expect(answers.map((r) => r.statusCode), [200, 200]);
    expect(api.to('refresh'), hasLength(2)); // at the start, and once here
    expect(
      api.to('me').map((r) => r.headers['Authorization']).last,
      'Bearer access-2',
    );
    expect(api.to('me'), hasLength(4));
  });

  test('a request that stays refused is not repeated forever', () async {
    final api = FakeApi({
      'refresh': [session(1), session(2)],
      'me': [failure(401, 'unauthorized', 'Tidak boleh.')],
    });
    final container = await _start(api, MemoryTokenStore('refresh-0'));
    await expectLater(
      container.read(authorizedDioProvider).get<Object?>('/me'),
      throwsA(isA<DioException>()),
    );
    expect(api.to('me'), hasLength(2));
  });

  test('a request explains why the session could not be renewed', () async {
    final api = FakeApi({
      'refresh': [offline],
    });
    final container = await _start(api, MemoryTokenStore('refresh-0'));
    try {
      await container.read(authorizedDioProvider).get<Object?>('/me');
      fail('should not succeed');
    } on DioException catch (error) {
      expect(ApiException.from(error).code, 'network');
    }
    expect(api.to('me'), isEmpty);
    expect(_state(container).status, SessionStatus.signedIn);
  });

  test('signing out works offline and beats a refresh on its way', () async {
    final store = MemoryTokenStore('refresh-0');
    final gate = Completer<void>();
    final api = FakeApi({
      'refresh': [session(1)],
      'logout': [offline],
    });
    api.before = (request) =>
        request.path.endsWith('refresh') ? gate.future : Future.value();
    final container = await _start(api, store);
    await container.read(sessionProvider.notifier).logout();
    gate.complete();
    await pumpEventQueue();

    expect(api.to('logout').single.data, {'refresh_token': 'refresh-0'});
    expect(_state(container).status, SessionStatus.signedOut);
    expect(store.token, isNull);
  });
}
