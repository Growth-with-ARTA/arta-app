import 'dart:async';
import 'dart:convert';

import 'package:arta/core/row_type.dart';
import 'package:arta/core/session/session_view_model.dart';
import 'package:arta/core/sync/local_row.dart';
import 'package:arta/core/sync/local_store.dart';
import 'package:arta/core/sync/sync_view_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _account = RowType.account;

/// ARTA without its screens, on a device that keeps its databases.
class _App {
  _App(this.api, {MemoryTokenStore? tokens, MemoryDevice? device})
    : tokens = tokens ?? MemoryTokenStore('refresh-0', '1'),
      device = device ?? MemoryDevice() {
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: fakeOverrides(api, this.tokens, this.device),
    );
    addTearDown(container.dispose);
    container.listen(syncProvider, (_, _) {});
    container.listen(unsentProvider, (_, _) {});
    container.listen(syncedAtProvider, (_, _) {});
    container.listen(localRowsProvider(_account), (_, _) {});
  }

  final FakeApi api;
  final MemoryTokenStore tokens;
  final MemoryDevice device;
  late final ProviderContainer container;

  Future<LocalStore> get store async {
    final store = await container.read(localStoreProvider.future);
    return store!;
  }

  List<LocalRow> get rows =>
      container.read(localRowsProvider(_account)).requireValue;

  int get unsent => container.read(unsentProvider).requireValue;

  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await pumpEventQueue();
    }
  }

  Future<void> sync() async {
    await container.read(syncProvider.notifier).sync();
    await settle();
  }

  List<Object?> sent(String method) => [
    for (final r in api.requests)
      if (r.method == method && !r.path.startsWith('/auth')) r.data,
  ];
}

FakeApi _api(Map<String, List<Reply>> replies) => FakeApi({
  'refresh': [session(1)],
  'sync': [page()],
  ...replies,
});

void main() {
  test('fetches everything again after an update that knows more', () async {
    final device = MemoryDevice();
    final before = _App(_api({}), device: device);
    await before.sync();
    // As ARTA 0.3.0 left it: it moved past rows that it did not know.
    final file = await device.open('1');
    await file.customStatement('PRAGMA user_version = 1');
    await file.close();
    before.container.dispose();

    final after = _App(
      _api({
        'sync': [
          page(recurring: [recurringJson('r', due: '2026-12-25')]),
        ],
      }),
      device: device,
    );
    await after.sync();
    expect(after.api.to('sync').first.uri.query, 'cursor=0');
    expect(await (await after.store).read(RowType.recurring), hasLength(1));
  });

  test('fetches page after page and remembers where it was', () async {
    final app = _App(
      _api({
        'sync?cursor=0': [
          page(accounts: [walletJson('a', 'Satu')], cursor: '5', hasMore: true),
        ],
        'sync?cursor=5': [
          page(accounts: [walletJson('b', 'Dua')], cursor: '9'),
        ],
        'sync?cursor=9': [
          page(
            accounts: [walletJson('a', 'Satu', archived: true)],
            cursor: '10',
          ),
        ],
      }),
    );
    await app.settle();
    expect(app.rows.map((r) => r.data['name']), ['Satu', 'Dua']);
    expect(app.container.read(syncedAtProvider), isNotNull);

    await app.sync();
    expect(app.rows.first.data['archived'], true);
    expect(app.rows, hasLength(2));
  });

  test('opens the stored data without a connection', () async {
    final device = MemoryDevice(), tokens = MemoryTokenStore('refresh-0', '1');
    final first = _App(
      _api({
        'sync': [
          page(accounts: [walletJson('a', 'Satu')]),
        ],
      }),
      device: device,
      tokens: tokens,
    );
    await first.settle();
    first.container.dispose();

    final second = _App(
      FakeApi({
        'refresh': [offline],
      }),
      device: device,
      tokens: tokens,
    );
    await second.settle();
    expect(second.rows.single.data['name'], 'Satu');
    expect(second.container.read(syncProvider).error?.code, 'network');
  });

  test('a new row is sent once more after a lost answer', () async {
    final app = _App(_api({}));
    await app.settle();
    final id = await (await app.store).add(_account, {'name': 'Baru'});
    app.api.replies['POST accounts'] = [offline, (201, walletJson(id, 'Baru'))];
    await app.sync();
    expect(app.unsent, 1);
    expect(app.rows.single.mark, SyncMark.waiting);
    expect(app.rows.single.data['name'], 'Baru');

    await app.sync();
    expect(app.unsent, 0);
    expect(app.rows.single.mark, SyncMark.synced);
    expect(app.sent('POST'), [
      {'name': 'Baru', 'id': id},
      {'name': 'Baru', 'id': id},
    ]);
  });

  test('two changes in a row build on each other', () async {
    final app = _App(
      _api({
        'sync': [
          page(accounts: [walletJson('a', 'Satu', version: 4)]),
        ],
        'PATCH a': [
          (200, walletJson('a', 'Dua', version: 5)),
          (200, walletJson('a', 'Tiga', version: 6)),
        ],
      }),
    );
    await app.settle();
    final store = await app.store;
    await store.change(_account, app.rows.single, {
      'name': 'Dua',
      'kind': 'bank', // Not a change, so it is not sent.
    });
    await app.settle();
    await store.change(_account, app.rows.single, {'name': 'Tiga'});
    await app.settle();
    expect(app.rows.single.data['name'], 'Tiga');
    expect(app.unsent, 2);

    await app.sync();
    expect(app.sent('PATCH'), [
      {'name': 'Dua', 'version': 4},
      {'name': 'Tiga', 'version': 5},
    ]);
    expect(app.unsent, 0);
  });

  test('a change after a new row that was not sent yet', () async {
    final app = _App(_api({}));
    await app.settle();
    final store = await app.store;
    final id = await store.add(_account, {'name': 'Baru'});
    await app.settle();
    await store.change(_account, app.rows.single, {'name': 'Lebih baru'});
    app.api.replies['POST accounts'] = [(201, walletJson(id, 'Baru'))];
    app.api.replies['PATCH $id'] = [
      (200, walletJson(id, 'Lebih baru', version: 2)),
    ];
    await app.sync();
    expect(app.sent('PATCH'), [
      {'name': 'Lebih baru', 'version': 1},
    ]);
    expect(app.rows.single.mark, SyncMark.synced);
  });

  group('a conflict', () {
    late _App app;

    setUp(() async {
      app = _App(
        _api({
          'sync': [
            page(accounts: [walletJson('a', 'Satu')]),
          ],
          'PATCH a': [conflict(walletJson('a', 'Dari HP lain', version: 2))],
        }),
      );
      await app.settle();
      await (await app.store).change(_account, app.rows.single, {
        'name': 'Punya saya',
      });
      await app.sync();
      expect(app.rows.single.mark, SyncMark.conflict);
      expect(app.rows.single.data['name'], 'Punya saya');
      expect(app.rows.single.server!['name'], 'Dari HP lain');
      await app.sync();
      expect(app.sent('PATCH'), hasLength(1), reason: 'waits for the user');
    });

    test('ends with the version of the server', () async {
      await (await app.store).discard(_account, 'a');
      await app.settle();
      expect(app.rows.single.mark, SyncMark.synced);
      expect(app.rows.single.data['name'], 'Dari HP lain');
    });

    test('ends with the version of the user', () async {
      app.api.replies['PATCH a'] = [
        (200, walletJson('a', 'Punya saya', version: 3)),
      ];
      await (await app.store).insist(_account, app.rows.single);
      await app.sync();
      expect(app.sent('PATCH').last, {'name': 'Punya saya', 'version': 2});
      expect(app.rows.single.mark, SyncMark.synced);
    });
  });

  test('what arrives in between turns into a conflict, not a loss', () async {
    final app = _App(
      _api({
        'refresh': [session(1)],
        'sync': [
          page(accounts: [walletJson('a', 'Satu')]),
          page(accounts: [walletJson('a', 'Dari HP lain', version: 2)]),
        ],
        'PATCH a': [
          offline,
          conflict(walletJson('a', 'Dari HP lain', version: 2)),
        ],
      }),
    );
    await app.settle();
    final store = await app.store;
    await store.change(_account, app.rows.single, {'name': 'Punya saya'});
    await app.sync();
    // Another tab of this browser fetched the other change meanwhile.
    await store.applyPage(
      page(accounts: [walletJson('a', 'Dari HP lain', version: 2)]).$2!
          as Map<String, dynamic>,
    );
    await app.sync();
    expect(app.sent('PATCH').last, {'name': 'Punya saya', 'version': 1});
    expect(app.rows.single.mark, SyncMark.conflict);
  });

  test('a refused change blocks only its own row and can be fixed', () async {
    final app = _App(
      _api({
        'sync': [
          page(accounts: [walletJson('a', 'Satu'), walletJson('b', 'Dua')]),
        ],
        'PATCH a': [
          failure(422, 'validation_failed', 'Periksa lagi.', {
            'name': 'Nama ini tidak bisa dipakai.',
          }),
          (200, walletJson('a', 'Benar', version: 2)),
        ],
        'PATCH b': [(200, walletJson('b', 'Baru', version: 2))],
      }),
    );
    await app.settle();
    final store = await app.store;
    LocalRow row(String id) => app.rows.singleWhere((r) => r.id == id);
    await store.change(_account, row('a'), {'name': 'Salah'});
    await store.change(_account, row('b'), {'name': 'Baru'});
    await app.sync();
    expect(row('a').mark, SyncMark.rejected);
    expect(row('a').message, 'Nama ini tidak bisa dipakai.');
    expect(row('b').mark, SyncMark.synced);
    expect(app.unsent, 1);

    await store.change(_account, row('a'), {'name': 'Benar'});
    await app.sync();
    expect(app.sent('PATCH').last, {'name': 'Benar', 'version': 1});
    expect(app.unsent, 0);
  });

  test('server trouble keeps everything for later', () async {
    for (final reply in [
      offline,
      failure(500, 'internal_error', 'Rusak.'),
      failure(429, 'rate_limited', 'Tunggu.'),
    ]) {
      final app = _App(
        _api({
          'accounts': [reply],
        }),
      );
      await app.settle();
      await (await app.store).add(_account, {'name': 'Baru'});
      await app.sync();
      expect(app.rows.single.mark, SyncMark.waiting, reason: '$reply');
      expect(app.container.read(syncProvider).error, isNotNull);
    }
  });

  test('an expired session keeps the changes for the same account', () async {
    final gone = failure(401, 'invalid_session', 'Sesi Anda berakhir.');
    final device = MemoryDevice();
    final app = _App(
      _api({
        'refresh': [session(1), gone],
        'accounts': [gone],
      }),
      device: device,
    );
    await app.settle();
    await (await app.store).add(_account, {'name': 'Belum terkirim'});
    await app.sync();
    expect(app.container.read(sessionProvider).status, SessionStatus.signedOut);
    app.container.dispose();

    final later = _App(
      FakeApi({
        'refresh': [offline],
      }),
      device: device,
    );
    await later.settle();
    expect(later.rows.single.data['name'], 'Belum terkirim');
  });

  test('signing out leaves nothing behind', () async {
    final device = MemoryDevice();
    final app = _App(
      _api({
        'sync': [
          page(accounts: [walletJson('a', 'Satu')]),
        ],
        'logout': [(204, null)],
      }),
      device: device,
    );
    await app.settle();
    // A sync is still on its way while the user leaves.
    final answer = Completer<void>();
    app.api.before = (r) =>
        r.path.startsWith('/sync') ? answer.future : Future.value();
    unawaited(app.container.read(syncProvider.notifier).sync());
    await app.settle();
    await app.container.read(syncProvider.notifier).signOut();
    answer.complete();
    await app.settle();

    final database = await device.open('1');
    for (final table in database.allTables) {
      expect(await database.select(table).get(), isEmpty);
    }
    expect(app.tokens.token, isNull);
  });

  test('the changes of one account never go out as another', () async {
    // Another tab of this browser signed in as someone else, so the refresh
    // token that both share now belongs to that account.
    final other = (
      200,
      {
        ...session(9).$2! as Map<String, Object?>,
        'user': {'id': '2', 'email': 'ada@example.com', 'display_name': 'Ada'},
      },
    );
    final app = _App(
      _api({
        'refresh': [session(1), other],
        'POST accounts': [
          failure(401, 'invalid_session', 'Kedaluwarsa.'),
          (201, walletJson('x', 'Salah alamat')),
        ],
      }),
    );
    await app.settle();
    await (await app.store).add(_account, {'name': 'Milik Budi'});
    await app.sync();
    expect(app.container.read(sessionProvider).userId, '2');
    expect(app.sent('POST'), hasLength(1), reason: 'only the one refused');
    expect(app.rows, isEmpty, reason: 'Ada sees her own data');

    final budi = await app.device.open('1');
    final kept = await budi.select(budi.outbox).get();
    expect(jsonDecode(kept.single.fields), {'name': 'Milik Budi'});
    expect(kept.single.problem, isNull);
  });

  test('starts over when the server was put back', () async {
    final app = _App(
      _api({
        'sync': [
          page(accounts: [walletJson('a', 'Lama', version: 7)], cursor: '99'),
          page(accounts: [walletJson('b', 'Dari backup')], reset: true),
        ],
      }),
    );
    await app.settle();
    await app.sync();
    expect(app.rows.map((r) => r.data['name']), ['Dari backup']);
  });

  test('offers waiting changes again when the server was put back', () async {
    final app = _App(
      _api({
        'sync': [
          page(accounts: [walletJson('a', 'Lama', version: 7)], cursor: '99'),
          page(accounts: [walletJson('b', 'Dari backup')], reset: true),
          page(),
        ],
        'PATCH a': [failure(404, 'not_found', 'Tidak ditemukan.')],
        'POST accounts': [(201, walletJson('a', 'Baru'))],
      }),
    );
    await app.settle();
    await (await app.store).change(_account, app.rows.single, {'name': 'Baru'});
    await app.sync();
    expect(app.rows.map((r) => r.data['name']), ['Dari backup', 'Baru']);
    expect(app.rows.last.data['kind'], 'bank', reason: 'still a whole row');

    await app.sync();
    final sent = app.sent('POST').single! as Map;
    expect(sent['id'], 'a');
    expect(sent['name'], 'Baru');
    expect(sent['kind'], 'bank');
    expect(sent.keys, isNot(contains('version')));
    expect(sent.keys, isNot(contains('balance')));
    expect(app.unsent, 0);
  });

  test('a change to a row that is gone does not break the list', () async {
    final app = _App(
      _api({
        'sync': [
          page(accounts: [walletJson('a', 'Satu')]),
        ],
        'PATCH hilang': [failure(404, 'not_found', 'Tidak ditemukan.')],
      }),
    );
    await app.settle();
    await (await app.store).change(
      _account,
      const LocalRow(
        id: 'hilang',
        data: {'name': 'Dulu'},
        server: null,
        mark: SyncMark.synced,
      ),
      {'name': 'Baru'},
    );
    await app.sync();
    expect(app.rows.map((r) => r.id), ['a']);
  });

  test('correcting a new row that the server already has', () async {
    final app = _App(_api({}));
    await app.settle();
    final store = await app.store;
    final id = await store.add(_account, {'name': 'Punya saya'});
    app.api.replies['POST accounts'] = [
      conflict(walletJson(id, 'Di server', version: 2)),
    ];
    app.api.replies['PATCH $id'] = [(200, walletJson(id, 'Benar', version: 3))];
    await app.sync();
    expect(app.rows.single.mark, SyncMark.conflict);
    await store.change(_account, app.rows.single, {'name': 'Benar'});
    await app.sync();
    expect(app.sent('POST'), hasLength(1));
    expect(app.sent('PATCH').single, {'name': 'Benar', 'version': 2});
    expect(app.rows.single.mark, SyncMark.synced);
  });

  for (final during in [false, true]) {
    test('follows a sign-out in another tab '
        '${during ? 'during' : 'before'} a sync', () async {
      final app = _App(
        _api({
          'sync': [
            page(accounts: [walletJson('a', 'Satu')]),
          ],
        }),
      );
      await app.settle();
      final other = await app.device.open('1');
      Future<void> signOutElsewhere() async {
        await other.wipe();
        await app.tokens.clear();
      }

      final asked = app.api.to('sync').length;
      if (during) {
        app.api.before = (_) => signOutElsewhere();
      } else {
        await signOutElsewhere();
      }
      await app.sync();
      expect(app.api.to('sync'), hasLength(asked + (during ? 1 : 0)));
      expect(
        app.container.read(sessionProvider).status,
        SessionStatus.signedOut,
      );
      for (final table in other.allTables) {
        expect(await other.select(table).get(), isEmpty);
      }
    });
  }

  test('a late answer does not bring an older version back', () async {
    final app = _App(
      _api({
        'sync': [
          page(accounts: [walletJson('a', 'Baru', version: 3)]),
          page(accounts: [walletJson('a', 'Lama', version: 2)]),
        ],
      }),
    );
    await app.settle();
    await app.sync();
    expect(app.rows.single.data['name'], 'Baru');
  });

  test('requests of the sync carry the account they belong to', () async {
    final app = _App(_api({}));
    await app.settle();
    final RequestOptions request = app.api.to('sync').first;
    expect(request.headers['Authorization'], 'Bearer access-1');
  });

  test('a transaction waits for the wallet that was refused', () async {
    final app = _App(
      _api({
        'accounts': [
          failure(422, 'invalid', 'Periksa isian.', {'name': 'Nama dipakai.'}),
        ],
        'transactions': [(201, transactionJson('t', account: 'x'))],
      }),
    );
    await app.settle();
    final store = await app.store;
    final wallet = await store.add(_account, {'name': 'BCA'});
    final held = await store.add(RowType.transaction, {
      'account_id': wallet,
      'amount': 1,
    });
    await store.add(RowType.transaction, {'account_id': 'lain', 'amount': 2});
    await app.sync();
    final sent = app.api
        .to('transactions')
        .map((r) => (r.data as Map)['amount']);
    expect(sent, [2]);
    expect(app.unsent, 2);

    // Undoing it cannot overtake it.
    final row = (await store.read(RowType.transaction))
        .singleWhere((r) => r.id == held);
    await store.change(RowType.transaction, row, {'deleted': true});
    await app.sync();
    expect(app.api.to(held), isEmpty);
    expect(app.unsent, 3);
  });

  test('keeping a change brings back a row deleted elsewhere', () async {
    final app = _App(
      _api({
        'sync': [
          page(transactions: [transactionJson('t')]),
        ],
        'PATCH t': [
          conflict(transactionJson('t', version: 2, deleted: true)),
          (200, transactionJson('t', version: 3, amount: 9)),
        ],
      }),
    );
    await app.settle();
    final store = await app.store;
    LocalRow row() => app.container
        .read(localRowsProvider(RowType.transaction))
        .requireValue
        .single;
    app.container.listen(localRowsProvider(RowType.transaction), (_, _) {});
    await app.settle();
    await store.change(RowType.transaction, row(), {'amount': 9});
    await app.sync();
    expect(row().hasProblem, true);
    await store.insist(RowType.transaction, row());
    await app.sync();
    expect(app.api.to('t').last.data, {
      'amount': 9,
      'deleted': false,
      'version': 2,
    });
    expect(row().hasProblem, false);
  });
}
