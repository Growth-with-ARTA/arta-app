import 'package:arta/app/router.dart';
import 'package:arta/core/format.dart';
import 'package:arta/core/row_type.dart';
import 'package:arta/core/sync/local_row.dart';
import 'package:arta/core/sync/row_actions.dart';
import 'package:arta/features/categories/data/category.dart';
import 'package:arta/features/payday/state/late_salary.dart';
import 'package:arta/features/profile/data/profile_repository.dart';
import 'package:arta/features/transactions/data/transaction.dart';
import 'package:arta/features/transactions/state/transactions_view_model.dart';
import 'package:arta/shared/inputs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

final _now = DateTime.now();
DateTime _from(int days) => DateTime(_now.year, _now.month, _now.day + days);

/// The start of the next period: within a week, on a day that every month has.
final _next = [for (var n = 1; n <= 7; n++) _from(n)]
    .firstWhere((day) => day.day <= 28);
final _start = DateTime(_next.year, _next.month - 1, _next.day);

String _label(DateTime start) =>
    monthOf(start) ?? 'Mulai ${formatDayMonth(start)}';

Map<String, Object?> _salary(
  String id, {
  required DateTime at,
  DateTime? countsOn,
}) => {
  ...transactionJson(
    id,
    type: 'income',
    amount: 4000000,
    category: 'g',
    at: apiMoment(at),
  ),
  'counts_on': countsOn == null ? null : apiDate(countsOn),
};

FakeApi _api({
  int? startDay,
  List<Map<String, Object?>> transactions = const [],
  List<Map<String, Object?>> recurring = const [],
  Reply? allocation,
}) {
  final sync =
      page(
            startDay: startDay ?? _next.day,
            accounts: [
              {
                ...walletJson('a', 'Rekening gaji'),
                'opening_date': apiDate(_from(-90)),
              },
              debtJson('p', 'Paylater', type: 'paylater', balance: -1200000),
            ],
            categories: [
              categoryJson('g', 'Gaji', type: 'income', bucket: null),
              categoryJson('l', 'Lainnya', type: 'income', bucket: null),
            ],
            transactions: transactions,
            recurring: recurring,
          ).$2!
          as Map<String, Object?>;
  sync['me'] = {
    ...profile(startDay: startDay ?? _next.day),
    'period': {'start': apiDate(_start), 'end': apiDate(_from(7))},
  };
  return FakeApi({
    'refresh': [session(1)],
    'sync': [(200, sync)],
    'transactions': [offline],
    if (allocation != null) 'allocation': [allocation],
  });
}

Future<void> _open(WidgetTester tester, FakeApi api, String path) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 2400);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(artaWith(api, MemoryTokenStore('refresh-0', '1')));
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider)
      .go(path);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _button(String label) => find.widgetWithText(FilledButton, label);

Future<void> _fill(WidgetTester tester, {String category = 'Gaji'}) async {
  await _tap(tester, find.byTooltip('Catat'));
  await _tap(tester, find.text('Pemasukan').last);
  await tester.enterText(find.byType(MoneyField).first, '4000000');
  await _tap(tester, find.text(category).last);
}

Map<String, Object?> _sent(FakeApi api) =>
    (api.to('transactions').last.data as Map).cast<String, Object?>();

/// The plan of today, with a bill of Rp1.200.000.
Reply _plan({int suggested = 1200000, bool? arrived = true}) => allocationReply(
  period: (apiDate(_start), apiDate(_from(7))),
  income: (4000000, 'recorded', 4000000, 0),
  arrived: arrived,
  needs: (1680000, 42, 'recurring', 0, 180000),
  savings: (1200000, 30),
  now: (suggested, suggested),
  billsPaid: {'p': 0},
  rows: [('savings', 'debt', 'smallest_debt', 'p', 1200000, 1200000)],
);

LocalRow _row(Map<String, Object?> data) => LocalRow(
  id: data['id']! as String,
  data: data,
  server: data,
  mark: .synced,
);

void main() {
  group('the two periods', () {
    LateSalary? find(
      DateTime day, {
      int startDay = 1,
      List<Map<String, Object?>> recorded = const [],
      String category = 'g',
      String? except,
    }) => LateSalary.find(
      me: Me.fromJson(profile(startDay: startDay)),
      day: day,
      categoryId: category,
      categories: [
        for (final (id, name) in [('g', 'Gaji'), ('l', 'Lainnya')])
          Category(_row(categoryJson(id, name, type: 'income', bucket: null))),
      ],
      recorded: [for (final r in recorded) Transaction(_row(r))],
      except: except,
    );

    test('only in the last seven days, and only for a salary', () {
      expect(find(DateTime(2026, 12, 24)), isNull);
      expect(find(DateTime(2026, 12, 25, 23))!.daysLeft, 7);
      expect(find(DateTime(2026, 12, 31))!.next, DateTime(2027));
      expect(find(DateTime(2027)), isNull);
      expect(find(DateTime(2026, 12, 30), category: 'l'), isNull);
    });

    test('follow the day on which periods start', () {
      final late = find(DateTime(2027, 1, 26), startDay: 28)!;
      expect(
        (late.start, late.next),
        (DateTime(2026, 12, 28), DateTime(2027, 1, 28)),
      );
      expect(find(DateTime(2027, 1, 28), startDay: 28), isNull);
    });

    test('the next is likely once this one has a salary', () {
      final november = _salary('n', at: DateTime(2026, 11, 30));
      final december = _salary('d', at: DateTime(2026, 12, 2));
      final day = DateTime(2026, 12, 30);
      bool likely(List<Map<String, Object?>> recorded, [String? except]) =>
          find(day, recorded: recorded, except: except)!.isLikelyNext;
      expect(likely([november]), isFalse);
      expect(likely([december]), isTrue);
      expect(likely([december], 'd'), isFalse);
      // It came in November, for December.
      expect(
        likely([
          {...november, 'counts_on': '2026-12-01'},
        ]),
        isTrue,
      );
    });
  });

  testWidgets('the form asks, and a salary for later opens no sheet', (
    tester,
  ) async {
    final api = _api(
      transactions: [_salary('s', at: _start.add(const Duration(hours: 9)))],
    );
    await _open(tester, api, '/transaksi');
    await _fill(tester, category: 'Lainnya');
    expect(find.text('Gaji ini untuk'), findsNothing);
    await _tap(tester, find.text('Lainnya').last);
    await _tap(tester, find.text('Gaji').last);
    expect(find.text('Gaji ini untuk'), findsOneWidget);
    expect(find.text(_label(_next)), findsOneWidget);
    expect(find.text('periode sekarang'), findsOneWidget);
    expect(find.textContaining('Saldo tetap bertambah'), findsOneWidget);

    // This period has one already, so the next is chosen.
    await _tap(tester, _button('Simpan'));
    expect(_sent(api)['counts_on'], apiDate(_next));
    expect(find.text('Sisihkan dulu?'), findsNothing);
  });

  testWidgets('the first salary of a period stays in it', (tester) async {
    final api = _api();
    await _open(tester, api, '/transaksi');
    await _fill(tester);
    await _tap(tester, _button('Simpan'));
    expect(_sent(api).containsKey('counts_on'), isFalse);
    expect(find.text('Sisihkan dulu?'), findsOneWidget);
  });

  testWidgets('a recorded one is moved and moved back', (tester) async {
    final today = DateTime(_now.year, _now.month, _now.day);
    final api = _api(transactions: [_salary('s', at: today)]);
    await _open(tester, api, '/transaksi/s');
    await _tap(tester, find.text('Sesuai tanggal masuknya'));
    expect(find.text('Gaji ini untuk kapan?'), findsOneWidget);
    await _tap(tester, find.text(_label(_next)).last);
    await _tap(tester, _button('Simpan'));
    expect(find.text('Gaji ini untuk kapan?'), findsNothing);
    expect(find.text('Masuk ${formatDate(today)}'), findsOneWidget);
    expect(find.text('Dihitung mulai'), findsNothing);

    await _tap(tester, find.text('Masuk ${formatDate(today)}'));
    await _tap(tester, find.text('periode sekarang'));
    await _tap(tester, _button('Simpan'));
    expect(find.text('Sesuai tanggal masuknya'), findsOneWidget);
  });

  testWidgets('editing something else keeps the choice', (tester) async {
    final today = DateTime(_now.year, _now.month, _now.day);
    final api = _api(
      transactions: [_salary('s', at: today, countsOn: _next)],
    );
    await _open(tester, api, '/transaksi/s');
    await _tap(tester, _button('Ubah'));
    await tester.enterText(find.byType(MoneyField).first, '4100000');
    await _tap(tester, _button('Simpan'));
    final sent = api.requests.lastWhere((r) => r.method == 'PATCH').data as Map;
    expect(sent['amount'], 4100000);
    expect(sent['counts_on'] ?? apiDate(_next), apiDate(_next));
  });

  testWidgets('another day keeps the next period, which is sent along', (
    tester,
  ) async {
    final today = DateTime(_now.year, _now.month, _now.day);
    final api = _api(
      transactions: [_salary('s', at: today, countsOn: _next)],
    );
    await _open(tester, api, '/transaksi');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    final seen = container.read(transactionsProvider).value!.single;
    await container.read(rowActionsProvider).change(
      RowType.transaction,
      seen.row,
      {
        'occurred_at': apiMoment(today.subtract(const Duration(hours: 1))),
        'counts_on': apiDate(_next),
      },
    );
    await tester.pumpAndSettle();
    final sent = api.requests.lastWhere((r) => r.method == 'PATCH').data as Map;
    expect(sent['counts_on'], apiDate(_next));
  });

  testWidgets('a recurring salary asks before the plan', (tester) async {
    final rule = {
      ...recurringJson(
        'r',
        type: 'income',
        amount: 4000000,
        merchant: 'Kantor',
        due: apiDate(_now),
      ),
      'category_id': 'g',
    };
    final api = _api(recurring: [rule]);
    String? id;
    api.before = (request) async {
      if (request.uri.pathSegments.last != 'confirm') return;
      id = (request.data as Map)['id'] as String;
      final sync = (api.replies['sync']!.single.$2! as Map)
          .cast<String, Object?>();
      api.replies['sync'] = [
        (
          200,
          {
            ...sync,
            'transactions': [_salary(id!, at: _now)],
            'cursor': '2',
          },
        ),
      ];
    };
    api.replies['confirm'] = [
      (
        200,
        {
          'recurring': {...rule, 'version': 2, 'next_due': apiDate(_from(30))},
        },
      ),
    ];
    await _open(tester, api, '/rencana');
    await _tap(tester, find.text('Kantor').first);
    await _tap(tester, _button('Ya, catat'));
    expect(find.text('Gaji ini untuk kapan?'), findsOneWidget);
    expect(find.text('Sisihkan dulu?'), findsNothing);
    api.replies[id!] = [offline];
    await _tap(tester, _button('Simpan'));
    // For this period, so the plan follows.
    expect(find.text('Gaji ini untuk kapan?'), findsNothing);
    expect(find.text('Sisihkan dulu?'), findsOneWidget);
  });

  testWidgets('a bill comes before saving, within the daily money', (
    tester,
  ) async {
    final api = _api(allocation: _plan(suggested: 500000));
    await _open(tester, api, '/transaksi');
    await _fill(tester);
    await _tap(tester, _button('Simpan'));
    expect(find.text('Bayar Paylater dulu?'), findsOneWidget);
    expect(find.textContaining('sisanya Rp700.000'), findsOneWidget);
    expect(
      tester.widget<MoneyField>(find.byType(MoneyField)).controller.text,
      '500.000',
    );
    await _tap(tester, _button('Catat pembayaran'));
    expect(find.text('Pembayaran Rp500.000 tercatat.'), findsOneWidget);
  });

  for (final (name, plan, shown) in [
    ('once the salary is there', _plan(), true),
    ('not while it is not', _plan(arrived: false), false),
    ('not when nothing can be moved', _plan(suggested: 0), false),
    ('not from an older server', _plan(arrived: null), false),
  ]) {
    testWidgets('Beranda points at the plan, $name', (tester) async {
      await _open(tester, _api(allocation: plan), '/');
      final row = find.text('Lunasi Paylater Rp1.200.000 dulu');
      expect(row, shown ? findsOneWidget : findsNothing);
      if (!shown) return;
      await _tap(tester, row);
      expect(find.text('Bisa dipindahkan sekarang'), findsOneWidget);
    });
  }

  testWidgets('a plan that waits can use the salary just before it', (
    tester,
  ) async {
    final month = DateTime(_now.year, _now.month);
    final api = _api(
      startDay: 1,
      transactions: [
        _salary('s', at: month.subtract(const Duration(hours: 30))),
      ],
      allocation: allocationReply(
        period: (
          apiDate(month),
          apiDate(DateTime(_now.year, _now.month + 1, 0)),
        ),
        income: (4000000, 'average', 0, 4000000),
        arrived: false,
        needs: (1680000, 42, 'average', 1680000, 0),
        savings: (1200000, 30),
        now: (640000, 640000),
      ),
    );
    await _open(tester, api, '/wawasan/rencana-alokasi');
    expect(find.text('Catat gaji'), findsOneWidget);
    await _tap(tester, find.textContaining('Pakai gaji'));
    expect(find.text('periode masuknya'), findsOneWidget);
    await _tap(tester, _button('Simpan'));
    final sent = api.requests.lastWhere((r) => r.method == 'PATCH').data as Map;
    expect(sent['counts_on'], apiDate(month));
    expect(find.textContaining('Pakai gaji'), findsNothing);
  });

  testWidgets('Beranda says that an earlier salary is in it', (tester) async {
    // The overview of the fixtures is about December.
    await _open(
      tester,
      _api(
        transactions: [
          _salary(
            's',
            at: DateTime(2026, 11, 29, 9),
            countsOn: DateTime(2026, 12),
          ),
        ],
      )..replies['overview'] = [overviewReply(income: 4000000)],
      '/',
    );
    expect(find.text('Termasuk gaji yang masuk 29 Nov.'), findsOneWidget);
  });
}
