import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:arta/core/api/api_client.dart';
import 'package:arta/core/db/local_database.dart';
import 'package:arta/core/hidden_amounts.dart';
import 'package:arta/core/session/token_store.dart';
import 'package:arta/core/sync/local_store.dart';
import 'package:arta/features/onboarding/data/intro_store.dart';
import 'package:arta/features/plan/state/reminders.dart';
import 'package:arta/main.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:sqlite3/sqlite3.dart' show Database, sqlite3;

/// A [Stream] of bytes is handed over as it comes in, anything else as JSON.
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
  List<Map<String, Object?>> recurring = const [],
  List<Map<String, Object?>> transactions = const [],
  List<Map<String, Object?>> budgets = const [],
  List<Map<String, Object?>> goals = const [],
  List<Map<String, Object?>> entries = const [],
  List<Map<String, Object?>> wishes = const [],
  String cursor = '1',
  bool hasMore = false,
  bool reset = false,
}) => (
  200,
  {
    'me': profile(admin: admin, startDay: startDay),
    'accounts': accounts,
    'categories': categories,
    'recurring': recurring,
    'transactions': transactions,
    'budgets': budgets,
    'goals': goals,
    'goal_entries': entries,
    'wishes': wishes,
    'cursor': cursor,
    'has_more': hasMore,
    'reset': reset,
  },
);

Reply overviewReply({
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
  List<Map<String, Object?>> budgets = const [],
  List<Map<String, Object?>> goals = const [],
  Map<String, Object?>? emergency,
  Map<String, Object?>? market,
  Map<String, Object?>? wishes,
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
      'budgets': budgets,
      'goals': goals,
      'emergency': emergency,
      'market': market,
      'wishes': wishes,
      'attention': [
        for (final id in toReconcile) {'type': 'reconcile', 'account_id': id},
        {'type': 'jenis_baru', 'account_id': 'x'},
      ],
    },
  );
}

Reply healthReply({
  (int, int, int?) surplus = (0, 0, null),
  (int, int?, double?) emergency = (0, null, null),
  int periods = 0,
  (int, int?, int?) obligations = (0, null, null),
  (int, int, int?) completeness = (0, 0, null),
}) => (
  200,
  {
    'period': {'start': '2026-12-01', 'end': '2026-12-31'},
    'surplus': {
      'income': surplus.$1,
      'spent': surplus.$2,
      'amount': surplus.$1 - surplus.$2,
      'percent': surplus.$3,
    },
    'emergency': {
      'saved': emergency.$1,
      'average': emergency.$2,
      'months': emergency.$3,
      'periods': periods,
    },
    'obligations': {
      'per_period': obligations.$1,
      'average': obligations.$2,
      'percent': obligations.$3,
      'periods': periods,
    },
    'completeness': {
      'recorded': surplus.$2,
      'adjusted': completeness.$1,
      'to_reconcile': completeness.$2,
      'percent': completeness.$3,
    },
  },
);

/// December, and November when [previous] is given. The benchmark follows from
/// the income; each piece is kind, category, bucket, amount, percent, previous.
Reply benchmarkReply({
  int income = 0,
  (int, int?) needs = (0, null),
  (int, int?) wants = (0, null),
  (int, int?) savings = (0, null),
  (int, int?) unallocated = (0, null),
  List<(String, String?, String, int, int?, int?)> pieces = const [],
  Map<String, Object?>? previous,
}) {
  Map<String, Object?> part((int, int?) p) => {'amount': p.$1, 'percent': p.$2};
  return (
    200,
    {
      'period': {'start': '2026-12-01', 'end': '2026-12-31'},
      'summary': {
        'income': income,
        'needs': part(needs),
        'wants': part(wants),
        'savings': part(savings),
        'unallocated': part(unallocated),
      },
      'benchmark': {
        'needs': part((income * 5 ~/ 10, 50)),
        'wants': part((income * 3 ~/ 10, 30)),
        'savings': part((income * 2 ~/ 10, 20)),
      },
      'breakdown': [
        for (final (kind, category, bucket, amount, percent, before) in pieces)
          {
            'kind': kind,
            'category_id': category,
            'bucket': bucket,
            'amount': amount,
            'percent': percent,
            'previous': before,
          },
      ],
      'previous': previous,
    },
  );
}

/// December and, when given, November. See [spendingPeriod].
Reply spendingReply([List<Map<String, Object?>>? periods]) => (
  200,
  {
    'periods': periods ?? [spendingPeriod()],
  },
);

/// Each piece is kind, category, amount, percent, count, previous; each habit
/// is merchant, category, amount, count.
Map<String, Object?> spendingPeriod({
  int month = 12,
  int total = 0,
  int? previous,
  List<(String, String?, int, int?, int, int?)> pieces = const [],
  (int, int, int) small = (50000, 0, 0),
  List<(String, String, int, int)> often = const [],
  int unrecorded = 0,
}) => {
  'period': {
    'start': '2026-$month-01',
    'end': '2026-$month-${month == 12 ? 31 : 30}',
  },
  'total': total,
  'previous': previous,
  'pieces': [
    for (final (kind, category, amount, percent, count, before) in pieces)
      {
        'kind': kind,
        'category_id': category,
        'bucket': 'wants',
        'amount': amount,
        'percent': percent,
        'count': count,
        'previous': before,
      },
  ],
  'small': {
    'limit': small.$1,
    'total': small.$2,
    'count': small.$3,
    'often': [
      for (final (merchant, category, amount, count) in often)
        {
          'merchant': merchant,
          'category_id': category,
          'amount': amount,
          'count': count,
        },
    ],
  },
  'unrecorded': {'out': unrecorded, 'in': 0},
};

/// Each step is applicable, met, and progress as value, target, percent. The
/// default is that of someone who has just begun.
Reply ladderReply({
  int current = 1,
  Map<int, (bool, bool?, (int, int, int?)?)> steps = const {},
  int multiplier = 3,
  String basis = 'expense',
  int? average,
  int periods = 0,
}) {
  final all = <int, (bool, bool?, (int, int, int?)?)>{
    1: (true, false, (0, 10000000, 0)),
    2: (true, true, (0, 0, null)),
    3: (true, null, null),
    4: (true, null, null),
    5: (true, null, null),
    6: (false, null, null),
    7: (true, false, null),
    ...steps,
  };
  return (
    200,
    {
      'current_step': current,
      'steps': [
        for (final MapEntry(key: number, value: (applies, met, progress))
            in all.entries)
          {
            'number': number,
            'applicable': applies,
            'met': met,
            'progress': progress == null
                ? null
                : {
                    'value': progress.$1,
                    'target': progress.$2,
                    'percent': progress.$3,
                  },
          },
      ],
      'emergency': {
        'multiplier': multiplier,
        'basis': basis,
        'average': average,
        'periods': periods,
      },
      'attribution': 'Ternak Uang (Timothy Ronald, Kalimasada)',
    },
  );
}

/// December, with a plan when [income] is given. Each row is from, kind, reason,
/// the id of its debt or goal, amount and needed.
Reply allocationReply({
  int periods = 3,
  int step = 1,
  (int, String, int, int)? income,
  (int, int, String, int, int) needs = (0, 0, 'average', 0, 0),
  (int, int, String) wants = (0, 0, 'share'),
  (int, int) savings = (0, 0),
  int needsShort = 0,
  int installmentsShort = 0,
  List<(String, String, String, String?, int, int)> rows = const [],
  (int, int, int) recorded = (0, 0, 0),
  (String, String) period = ('2026-12-01', '2026-12-31'),
  // An older server sends none of these.
  bool? arrived,
  (int, int)? now,
  Map<String, Object?> needsMore = const {},
  Map<String, int> billsPaid = const {},
}) => (
  200,
  {
    'period': {'start': period.$1, 'end': period.$2},
    'periods': periods,
    'summary': {
      'income': income?.$3 ?? 0,
      'needs': {'amount': recorded.$1, 'percent': null},
      'wants': {'amount': recorded.$2, 'percent': null},
      'savings': {'amount': recorded.$3, 'percent': null},
      'unallocated': {'amount': 0, 'percent': null},
    },
    'plan': income == null
        ? null
        : {
            'current_step': step,
            'income': {
              'amount': income.$1,
              'basis': income.$2,
              'recorded': income.$3,
              'average': income.$4,
              'salary_arrived': ?arrived,
            },
            'needs': {
              'amount': needs.$1,
              'percent': needs.$2,
              'basis': needs.$3,
              'average': needs.$4,
              'recurring': needs.$5,
              ...needsMore,
            },
            if (now != null) 'now': {'available': now.$1, 'suggested': now.$2},
            'wants': {
              'amount': wants.$1,
              'percent': wants.$2,
              'basis': wants.$3,
            },
            'savings': {'amount': savings.$1, 'percent': savings.$2},
            'needs_short': needsShort,
            'installments_short': installmentsShort,
            'rows': [
              for (final (from, kind, reason, id, amount, needed) in rows)
                {
                  'from': from,
                  'kind': kind,
                  'reason': reason,
                  'account_id': kind == 'debt' ? id : null,
                  'goal_id': kind == 'goal' ? id : null,
                  'amount': amount,
                  'needed': needed,
                  if (billsPaid[id] case final paid?) ...{
                    'bill': true,
                    'paid': paid,
                  },
                },
            ],
          },
  },
);

/// Each row is the year, the deposits, the gain and the real value.
Reply compoundingReply({
  int initial = 0,
  int monthly = 0,
  num returnPercent = 5,
  num inflationPercent = 0,
  List<(int, int, int, int)> rows = const [(1, 0, 0, 0)],
}) => (
  200,
  {
    'scenario': {
      'initial': initial,
      'monthly': monthly,
      'return_percent': returnPercent,
      'years': rows.length,
      'inflation_percent': inflationPercent,
    },
    'rows': [
      for (final (year, deposits, gain, real) in rows)
        {
          'year': year,
          'deposits': deposits,
          'gain': gain,
          'value': deposits + gain,
          'real_value': real,
        },
    ],
  },
);

Map<String, Object?> walletJson(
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

Map<String, Object?> debtJson(
  String id,
  String name, {
  String type = 'credit_card',
  int balance = -250000,
}) => {
  ...walletJson(id, name, balance: balance, kind: 'debt', role: 'debt'),
  'debt_type': type,
};

Map<String, Object?> categoryJson(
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

Map<String, Object?> transactionJson(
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
  bool skipBalance = false,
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
  'skip_balance': skipBalance,
  'deleted': deleted,
};

Map<String, Object?> recurringJson(
  String id, {
  int version = 1,
  String type = 'expense',
  int amount = 350000,
  String merchant = 'Internet rumah',
  String unit = 'month',
  int every = 1,
  required String due,
  bool deleted = false,
}) => {
  ...transactionJson(
    id,
    version: version,
    type: type,
    amount: amount,
    merchant: merchant,
    deleted: deleted,
  )..removeWhere((key, _) => key == 'occurred_at' || key == 'skip_balance'),
  'unit': unit,
  'every': every,
  'next_due': due,
};

Map<String, Object?> budgetJson(
  String id, {
  int version = 1,
  String? category,
  int amount = 1500000,
  bool deleted = false,
}) => {
  'id': id,
  'version': version,
  'category_id': category,
  'amount': amount,
  'deleted': deleted,
};

Map<String, Object?> budgetFiguresJson(String id, int spent, int amount) => {
  'budget_id': id,
  'spent': spent,
  'left': amount - spent,
  'percent': spent * 100 ~/ amount,
  'status': spent > amount
      ? 'over'
      : spent * 100 >= amount * 80
      ? 'near'
      : 'safe',
};

Map<String, Object?> goalJson(
  String id,
  String name, {
  int version = 1,
  String kind = 'general',
  int? target = 12000000,
  String? deadline,
  int priority = 2,
  String status = 'active',
  String purpose = '',
  String current = '',
}) => {
  'purpose': purpose,
  'current': current,
  'id': id,
  'version': version,
  'name': name,
  'kind': kind,
  'target_amount': target,
  'deadline': deadline,
  'priority': priority,
  'status': status,
  'sort_order': null,
};

Map<String, Object?> goalFiguresJson(
  String id,
  int saved, {
  int? target = 12000000,
  int? periodsLeft,
  int? perPeriod,
}) => {
  'goal_id': id,
  'saved': saved,
  'target': target,
  'percent': target == null ? null : saved * 100 ~/ target,
  'periods_left': periodsLeft,
  'per_period': perPeriod,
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
        [
          if (name == 'overview') overviewReply(),
          if (name == 'health') healthReply(),
          if (name == 'benchmark') benchmarkReply(),
          if (name == 'spending') spendingReply(),
          if (name == 'ladder') ladderReply(),
          if (name == 'allocation') allocationReply(),
          if (name == 'compounding') compoundingReply(),
          if (name == 'conversations' ||
              name == 'memories' ||
              name == 'insights' ||
              name == 'calendar')
            (200, {'items': <Object>[]}),
        ];
    final (status, json) = queue.length > 1 ? queue.removeAt(0) : queue.first;
    if (status == 0) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    if (json is Stream<Uint8List>) return ResponseBody(json, status);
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

class MemoryIntroStore implements IntroStore {
  MemoryIntroStore({this.seen = true});

  bool seen;

  @override
  Future<bool> isSeen() async => seen;

  @override
  Future<void> markSeen() async => seen = true;
}

class MemoryHiddenAmountsStore implements HiddenAmountsStore {
  MemoryHiddenAmountsStore({this.hidden = false});

  bool hidden;

  @override
  Future<bool> read() async => hidden;

  @override
  Future<void> write({required bool hidden}) async => this.hidden = hidden;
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
  IntroStore? intro,
  HiddenAmountsStore? amounts,
]) => [
  dioProvider.overrideWithValue(fakeDio(api)),
  tokenStoreProvider.overrideWithValue(store),
  databaseOpenerProvider.overrideWithValue((device ?? MemoryDevice()).open),
  introStoreProvider.overrideWithValue(intro ?? MemoryIntroStore()),
  hiddenAmountsStoreProvider.overrideWithValue(
    amounts ?? MemoryHiddenAmountsStore(),
  ),
  // Last: plan_test.dart puts its own in this place.
  remindersProvider.overrideWithValue(null),
];

Widget artaWith(
  FakeApi api,
  TokenStore store, [
  MemoryDevice? device,
  IntroStore? intro,
  HiddenAmountsStore? amounts,
]) => ArtaRoot(overrides: fakeOverrides(api, store, device, intro, amounts));
