import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:arta/core/api/api_client.dart';
import 'package:arta/core/db/local_database.dart';
import 'package:arta/core/sync/local_store.dart';
import 'package:arta/features/auth/data/token_store.dart';
import 'package:arta/main.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:sqlite3/sqlite3.dart' show Database, sqlite3;

typedef Reply = (int status, Object? json);

const offline = (0, null);

Reply failure(
  int status,
  String code,
  String message, [
  Map<String, String>? fields,
]) => (
  status,
  {
    'error': {'code': code, 'message': message, 'fields': ?fields},
  },
);

Reply session(int n) => (
  200,
  {
    'access_token': 'access-$n',
    'expires_in': 900,
    'refresh_token': 'refresh-$n',
    'user': {'id': '1', 'email': 'budi@example.com', 'display_name': 'Budi'},
  },
);

Map<String, Object?> profile({bool admin = false, int startDay = 1}) => {
  'id': '1',
  'email': 'budi@example.com',
  'display_name': 'Budi',
  'is_admin': admin,
  'period_start_day': startDay,
  'period': {'start': '2026-12-01', 'end': '2026-12-31'},
};

/// One page of /sync.
Reply page({
  bool admin = false,
  int startDay = 1,
  List<Map<String, Object?>> accounts = const [],
  List<Map<String, Object?>> categories = const [],
  List<Map<String, Object?>> transactions = const [],
  String cursor = '1',
  bool hasMore = false,
  bool reset = false,
}) => (
  200,
  {
    'me': profile(admin: admin, startDay: startDay),
    'accounts': accounts,
    'categories': categories,
    'transactions': transactions,
    'cursor': cursor,
    'has_more': hasMore,
    'reset': reset,
  },
);

Reply ringkasan({
  int money = 9876000,
  int debt = 0,
  int income = 0,
  (int, int?) needs = (0, null),
  (int, int?) wants = (0, null),
  (int, int?) savings = (0, null),
  (int, int?) unallocated = (0, null),
  int out = 0,
  int into = 0,
  List<String> toReconcile = const [],
}) {
  Map<String, Object?> part((int, int?) p) => {'amount': p.$1, 'percent': p.$2};
  return (
    200,
    {
      'period': {'start': '2026-12-01', 'end': '2026-12-31'},
      'total_money': money,
      'total_debt': debt,
      'net': money - debt,
      'summary': {
        'income': income,
        'needs': part(needs),
        'wants': part(wants),
        'savings': part(savings),
        'unallocated': part(unallocated),
      },
      'unrecorded': {'out': out, 'in': into},
      'attention': [
        for (final id in toReconcile) {'type': 'reconcile', 'account_id': id},
        {'type': 'jenis_baru', 'account_id': 'x'},
      ],
    },
  );
}

Map<String, Object?> wallet(
  String id,
  String name, {
  int version = 1,
  int balance = 1500000,
  String kind = 'bank',
  String role = 'daily',
  bool archived = false,
}) => {
  'id': id,
  'version': version,
  'sort_order': 1,
  'name': name,
  'kind': kind,
  'role': role,
  'debt_type': null,
  'counts_as_need': false,
  'paid_in_full': false,
  'opening_balance': balance,
  'opening_date': '2026-12-01',
  'archived': archived,
  'balance': balance,
  'reconciled_at': null,
};

Map<String, Object?> debt(
  String id,
  String name, {
  String type = 'credit_card',
  int balance = -250000,
}) => {
  ...wallet(id, name, balance: balance, kind: 'debt', role: 'debt'),
  'debt_type': type,
};

Map<String, Object?> kategori(
  String id,
  String name, {
  int version = 1,
  int order = 1,
  String type = 'expense',
  String? bucket = 'needs',
  bool archived = false,
}) => {
  'id': id,
  'version': version,
  'sort_order': order,
  'name': name,
  'type': type,
  'bucket': bucket,
  'archived': archived,
};

Map<String, Object?> catatan(
  String id, {
  int version = 1,
  String type = 'expense',
  int amount = 25000,
  int fee = 0,
  String account = 'a',
  String? to,
  String? category = 'm',
  String at = '2026-12-20T05:00:00Z',
  String merchant = '',
  String note = '',
  bool deleted = false,
}) => {
  'id': id,
  'version': version,
  'type': type,
  'account_id': account,
  'to_account_id': to,
  'amount': amount,
  'fee': fee,
  'category_id': category,
  'occurred_at': at,
  'merchant': merchant,
  'note': note,
  'deleted': deleted,
};

Reply conflict(Map<String, Object?> current) => (
  409,
  {
    'error': {'code': 'conflict', 'message': 'Data ini sudah berubah.'},
    'current': current,
  },
);

Map<String, Object?> person(String name, String status) => {
  'id': name,
  'display_name': name,
  'email': '${name.toLowerCase()}@example.com',
  'status': status,
  'created_at': '2026-12-24T02:15:00Z',
  'decided_at': null,
};

Reply people(List<Map<String, Object?>> items) => (200, {'items': items});

/// Answers by the last part of the path, with the query or the method when that
/// is listed, one reply after the other; the last one repeats. The status 0
/// stands for a lost connection.
class FakeApi implements HttpClientAdapter {
  FakeApi(this.replies);

  final Map<String, List<Reply>> replies;
  final requests = <RequestOptions>[];

  /// Runs before a request is answered.
  Future<void> Function(RequestOptions request)? before;

  List<RequestOptions> to(String name) =>
      requests.where((r) => r.uri.pathSegments.last == name).toList();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await before?.call(options);
    final name = options.uri.pathSegments.last;
    final queue =
        replies['$name?${options.uri.query}'] ??
        replies['${options.method} $name'] ??
        replies[name] ??
        [if (name == 'overview') ringkasan()];
    final (status, json) = queue.length > 1 ? queue.removeAt(0) : queue.first;
    if (status == 0) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return ResponseBody.fromString(
      json == null ? '' : jsonEncode(json),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.token, this.userId]);

  String? token;
  String? userId;

  @override
  Future<String?> read() async => token;

  @override
  Future<String?> readUserId() async => userId;

  @override
  Future<void> write(String token, {required String userId}) async {
    this.token = token;
    this.userId = userId;
  }

  @override
  Future<void> clear() async => token = userId = null;
}

/// The databases of a device: they outlive the app, like files do.
class MemoryDevice {
  final _files = <String, Database>{};

  Future<LocalDatabase> open(String userId) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    return LocalDatabase(
      DatabaseConnection(
        NativeDatabase.opened(
          _files[userId] ??= sqlite3.openInMemory(),
          closeUnderlyingOnClose: false,
        ),
        closeStreamsSynchronously: true,
      ),
    );
  }
}

Dio fakeDio(FakeApi api) =>
    Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))
      ..httpClientAdapter = api;

List<Override> fakeOverrides(
  FakeApi api,
  TokenStore store, [
  MemoryDevice? device,
]) => [
  dioProvider.overrideWithValue(fakeDio(api)),
  tokenStoreProvider.overrideWithValue(store),
  databaseOpenerProvider.overrideWithValue((device ?? MemoryDevice()).open),
];

Widget artaWith(FakeApi api, TokenStore store, [MemoryDevice? device]) =>
    ArtaRoot(overrides: fakeOverrides(api, store, device));
