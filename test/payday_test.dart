import 'package:arta/app/router.dart';
import 'package:arta/core/format.dart';
import 'package:arta/shared/inputs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

final _now = DateTime.now();
String _day(int offset) =>
    apiDate(DateTime(_now.year, _now.month, _now.day + offset));

/// The period runs from ten days ago until [end] days from now.
FakeApi _api({
  int end = 10,
  int periodEnd = 10,
  bool plan = true,
  String kind = 'buffer',
  String? debt,
  List<Map<String, Object?>> more = const [],
  List<Map<String, Object?>> transactions = const [],
  List<Map<String, Object?>> recurring = const [],
  String salary = 'Gaji',
}) {
  Map<String, Object?> body(Reply reply) => reply.$2! as Map<String, Object?>;
  final sync = body(
    page(
      accounts: [
        {...walletJson('a', 'BRI'), 'opening_date': _day(-40)},
        ...more,
      ],
      categories: [
        categoryJson('g', salary, type: 'income', bucket: null),
        categoryJson('l', 'Lainnya', type: 'income', bucket: null),
      ],
      transactions: transactions,
      recurring: recurring,
    ),
  );
  sync['me'] = {
    ...profile(),
    'period': {'start': _day(-10), 'end': _day(periodEnd)},
  };
  final allocation = body(
    allocationReply(
      income: plan ? (5000000, 'recorded', 5000000, 4800000) : null,
      savings: (1500000, 30),
      rows: [
        ('savings', 'debt', 'installment', 'k', 200000, 200000),
        ('savings', kind, 'first_step', debt, 1300000, 8000000),
      ],
    ),
  );
  allocation['period'] = {'start': _day(-10), 'end': _day(end)};
  return FakeApi({
    'refresh': [session(1)],
    'sync': [(200, sync)],
    'allocation': [(200, allocation)],
    'accounts': [offline],
    'transactions': [offline],
  });
}

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  MemoryHiddenAmountsStore? amounts,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 1800);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    artaWith(api, MemoryTokenStore('refresh-0', '1'), null, null, amounts),
  );
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider)
      .go('/transaksi');
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _button(String label) => find.widgetWithText(FilledButton, label);

Future<void> _record(WidgetTester tester, {String category = 'Gaji'}) async {
  await _tap(tester, find.byTooltip('Catat'));
  await _tap(tester, find.text('Pemasukan').last);
  await tester.enterText(find.byType(MoneyField).first, '5000000');
  await _tap(tester, find.text(category).last);
  await _tap(tester, _button('Simpan'));
}

String _amount(WidgetTester tester) =>
    tester.widget<MoneyField>(find.byType(MoneyField)).controller.text;

Map<String, Object?> _sent(FakeApi api, String name, [int index = 0]) =>
    (api.to(name)[index].data as Map).cast<String, Object?>();

void main() {
  final buffer = walletJson('b', 'Tabungan', role: 'buffer');
  final title = find.text('Sisihkan dulu?');

  testWidgets('one tap puts aside what the plan says', (tester) async {
    final api = _api(more: [buffer]);
    // The first request fails, so both stay to be read from the queue.
    api.replies['transactions'] = [
      (200, transactionJson('s', type: 'income', category: 'g')),
      offline,
    ];
    await _open(tester, api);
    await _record(tester);

    expect(title, findsOneWidget);
    expect(_amount(tester), '1.300.000');
    expect(find.text('Tabungan'), findsWidgets);
    expect(find.textContaining('ARTA hanya mencatat'), findsOneWidget);

    await _tap(tester, _button('Sisihkan'));
    expect(title, findsNothing);
    expect(find.text('Tersimpan: Rp1.300.000 disisihkan.'), findsOneWidget);
    final transfer = _sent(api, 'transactions', 1);
    expect(transfer['type'], 'transfer');
    expect(transfer['account_id'], 'a');
    expect(transfer['to_account_id'], 'b');
    expect(transfer['amount'], 1300000);

    // Once per period, also for a second salary.
    await _record(tester);
    expect(title, findsNothing);
  });

  testWidgets('makes the missing wallet in the same tap', (tester) async {
    final api = _api();
    await _open(tester, api);
    await _record(tester);
    expect(find.text('Cadangan'), findsOneWidget);
    expect(find.text('Ke dompet baru'), findsOneWidget);
    await _tap(tester, _button('Buat dompet dan sisihkan'));
    expect(title, findsNothing);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    container.read(routerProvider).go('/dompet');
    await tester.pumpAndSettle();
    expect(find.text('Cadangan'), findsWidgets);
  });

  testWidgets('without a plan it is as much as the last time', (tester) async {
    await _open(
      tester,
      _api(
        plan: false,
        more: [buffer],
        transactions: [
          transactionJson(
            't',
            type: 'transfer',
            amount: 750000,
            to: 'b',
            category: null,
            at: '${_day(-30)}T05:00:00Z',
          ),
        ],
      ),
    );
    await _record(tester);
    expect(_amount(tester), '750.000');
    expect(find.textContaining('yang terakhir Anda sisihkan'), findsOneWidget);
    await _tap(tester, _button('Lewati'));
    expect(title, findsNothing);
  });

  testWidgets('a plan of a period that is over is not used', (tester) async {
    // Offline since then: the device does not know the new period yet.
    await _open(tester, _api(end: -1, periodEnd: -1, more: [buffer]));
    await _record(tester);
    expect(title, findsOneWidget);
    expect(_amount(tester), '');
    await _tap(tester, _button('Sisihkan'));
    expect(find.text('Isi nominalnya.'), findsOneWidget);
  });

  testWidgets('a debt of the plan gets the money itself', (tester) async {
    await _open(
      tester,
      _api(kind: 'debt', debt: 'k', more: [debtJson('k', 'Kartu')]),
    );
    await _record(tester);
    expect(find.text('Kartu'), findsOneWidget);
    expect(_button('Sisihkan'), findsOneWidget);
  });

  testWidgets('asks too when ARTA opened on Transaksi', (tester) async {
    // Beranda, which keeps the profile, never came on screen then.
    tester.platformDispatcher.defaultRouteNameTestValue = '/transaksi';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await _open(tester, _api(more: [buffer]));
    await _record(tester);
    expect(title, findsOneWidget);
    expect(_amount(tester), '1.300.000');
  });

  testWidgets('knows a salary by another name', (tester) async {
    await _open(tester, _api(more: [buffer], salary: 'Upah kantor'));
    await _record(tester, category: 'Upah kantor');
    expect(title, findsOneWidget);
  });

  testWidgets('other income asks nothing', (tester) async {
    await _open(tester, _api(more: [buffer]));
    await _record(tester, category: 'Lainnya');
    expect(title, findsNothing);
  });

  testWidgets('asks after a recurring salary, not when it is skipped', (
    tester,
  ) async {
    for (final confirmed in [true, false]) {
      final rule = {
        ...recurringJson(
          'r',
          type: 'income',
          amount: 5000000,
          merchant: 'Kantor',
          due: _day(0),
        ),
        'category_id': 'g',
      };
      final later = {...rule, 'version': 2, 'next_due': _day(30)};
      final api = _api(more: [buffer], recurring: [rule]);
      api.replies['confirm'] = [
        (200, {'recurring': later}),
      ];
      api.replies['skip'] = [(200, later)];
      await _open(tester, api);
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
          .read(routerProvider)
          .go('/rencana');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Kantor').first);
      await _tap(tester, _button(confirmed ? 'Ya, catat' : 'Lewati kali ini'));
      expect(title, confirmed ? findsOneWidget : findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    }
  });

  testWidgets('keeps the suggestion covered while amounts are hidden', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(
      tester,
      _api(more: [buffer]),
      amounts: MemoryHiddenAmountsStore(hidden: true),
    );
    await _record(tester);
    expect(title, findsOneWidget);
    expect(
      find.bySemanticsLabel('Nominal, nominal disembunyikan'),
      findsOneWidget,
    );
    await _tap(tester, _button('Sisihkan'));
    expect(find.text('Tersimpan: Rp•••••• disisihkan.'), findsOneWidget);
    semantics.dispose();
  });
}
