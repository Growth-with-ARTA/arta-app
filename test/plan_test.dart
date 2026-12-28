import 'package:arta/app/router.dart';
import 'package:arta/core/format.dart';
import 'package:arta/features/plan/state/reminders.dart';
import 'package:arta/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

String _day(int offset) {
  final now = DateTime.now();
  return apiDate(DateTime(now.year, now.month, now.day + offset));
}

Reply _sync(List<Map<String, Object?>> rules, {String cursor = '1'}) => page(
  accounts: [
    walletJson('a', 'BRI'),
    walletJson('b', 'GoPay', kind: 'ewallet'),
  ],
  categories: [
    categoryJson('m', 'Tagihan'),
    categoryJson('g', 'Gaji', type: 'income', bucket: null),
  ],
  recurring: rules,
  cursor: cursor,
);

FakeApi _api(
  List<Map<String, Object?>> rules, [
  Map<String, List<Reply>> replies = const {},
]) => FakeApi({
  'refresh': [session(1)],
  'sync': [_sync(rules)],
  ...replies,
});

class _FakeReminders implements Reminders {
  bool allow = true;
  List<Reminder> planned = [];
  DateTime? daily;
  int asked = 0;

  @override
  Future<bool> allowed() async {
    asked++;
    return allow;
  }

  @override
  Future<void> replaceWith(List<Reminder> reminders, {DateTime? daily}) async {
    planned = reminders;
    this.daily = daily;
  }
}

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/rencana',
  double textScale = 1,
  Reminders? reminders,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(textScale == 1 ? 390 : 360, 1600);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ArtaRoot(
      overrides: [
        ...fakeOverrides(api, MemoryTokenStore('refresh-0', '1'))..removeLast(),
        remindersProvider.overrideWithValue(reminders),
      ],
    ),
  );
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider)
      .go(path);
  await tester.pumpAndSettle();
}

Finder _button(String label) => find.widgetWithText(FilledButton, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('plans something that comes back, without a connection', (
    tester,
  ) async {
    final api = _api([], {
      'recurring': [offline],
    });
    await _open(tester, api);
    await _tap(tester, _button('Tambah transaksi berulang'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nominal'),
      '350000',
    );
    await _tap(tester, find.text('Tagihan'));
    await _tap(tester, find.text('Setiap bulan'));
    await _tap(tester, find.text('Setiap 2 minggu'));
    await _tap(tester, _button('Simpan'));
    expect({...api.to('recurring').last.data as Map}..remove('id'), {
      'type': 'expense',
      'account_id': 'a',
      'category_id': 'm',
      'amount': 350000,
      'fee': 0,
      'unit': 'week',
      'every': 2,
      'next_due': _day(0),
      'merchant': '',
      'note': '',
    });
    expect(find.text('Menunggu sinkron'), findsWidgets);
  });

  testWidgets('records what is due only after a yes, once', (tester) async {
    final settled = recurringJson('r', version: 2, due: _day(30));
    Reply done(int status) => (
      status,
      {
        'transaction': transactionJson('t', amount: 365000),
        'recurring': settled,
      },
    );
    final api = _api([], {
      'sync': [
        _sync([recurringJson('r', due: _day(-2))]),
      ],
      'confirm': [offline, done(200)],
    });
    await _open(tester, api, path: '/');
    expect(find.text('Menunggu konfirmasi'), findsOneWidget);
    expect(
      find.text('Terlewat, ${formatDate(DateTime.parse(_day(-2)))}'),
      findsOneWidget,
    );
    expect(api.to('confirm'), isEmpty);

    await _tap(tester, find.text('Internet rumah'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nominal'),
      '365000',
    );
    await _tap(tester, _button('Ya, catat'));
    expect(find.textContaining('Tidak bisa tersambung'), findsWidgets);
    api.replies['sync'] = [
      _sync([settled], cursor: '2'),
    ];
    await _tap(tester, _button('Ya, catat'));
    final [first, second] = api.to('confirm');
    expect(first.data, second.data); // the same id, so never twice
    expect(first.data['due'], _day(-2));
    expect(first.data['amount'], 365000);
    expect(
      find.text(
        'Rp365.000 tercatat. Berikutnya '
        '${formatDate(DateTime.parse(_day(30)))}.',
      ),
      findsOneWidget,
    );
    expect(find.text('Menunggu konfirmasi'), findsNothing);
  });

  testWidgets('skips one, and says when another device was faster', (
    tester,
  ) async {
    final rule = recurringJson('r', due: _day(0));
    final moved = recurringJson('r', version: 2, due: _day(30));
    final api = _api(
      [rule],
      {
        'skip': [conflict(moved)],
      },
    );
    await _open(tester, api, path: '/');
    await _tap(tester, find.text('Jatuh tempo hari ini'));
    api.replies['sync'] = [
      _sync([rule]),
      _sync([moved], cursor: '2'),
    ];
    await _tap(tester, _button('Lewati kali ini'));
    expect(api.to('skip').single.data, {'due': _day(0)});
    expect(find.textContaining('sudah diselesaikan'), findsOneWidget);
    await _tap(tester, _button('Tutup'));
    expect(find.text('Menunggu konfirmasi'), findsNothing);
  });

  testWidgets('changes and deletes a rule', (tester) async {
    final rule = recurringJson('r', unit: 'month', every: 2, due: _day(1));
    final api = _api(
      [rule],
      {
        'PATCH r': [
          (200, {...rule, 'version': 2, 'amount': 400000}),
          (200, {...rule, 'version': 3, 'deleted': true}),
        ],
      },
    );
    await _open(tester, api);
    expect(find.text('Setiap 2 bulan · Besok'), findsOneWidget);
    expect(find.text('Menunggu konfirmasi'), findsNothing);
    await _tap(tester, find.text('Internet rumah'));
    await _tap(tester, _button('Ubah'));
    // A rhythm this app does not offer stays as it is.
    expect(find.text('Setiap 2 bulan'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nominal'),
      '400000',
    );
    await _tap(tester, _button('Simpan'));
    expect(api.to('r').single.data, {'amount': 400000, 'version': 1});

    await _tap(tester, find.text('Internet rumah'));
    await _tap(tester, _button('Hapus'));
    expect(api.to('r').last.data, {'deleted': true, 'version': 2});
    expect(find.text('Internet rumah'), findsNothing);
    expect(find.text('Urungkan'), findsOneWidget);
  });

  testWidgets('reminds only when asked to, and stops at sign-out', (
    tester,
  ) async {
    final reminders = _FakeReminders()..allow = false;
    await _open(
      tester,
      _api([
        recurringJson('r', due: _day(3)),
        recurringJson('s', merchant: 'Sewa', due: _day(-1)),
      ]),
      reminders: reminders,
    );
    await _tap(tester, find.text('Ingatkan di HP ini'));
    expect(find.textContaining('belum diizinkan'), findsOneWidget);
    expect(reminders.planned, isEmpty);

    reminders.allow = true;
    await _tap(tester, find.text('Ingatkan di HP ini'));
    final at = DateTime.parse(_day(3)).add(const Duration(hours: 8));
    expect(reminders.planned, [
      (
        title: 'Internet rumah',
        body: 'Jatuh tempo hari ini. Buka ARTA untuk mengonfirmasi.',
        at: at,
      ),
    ]);

    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider)
        .go('/akun');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Keluar'));
    await _tap(tester, _button('Ya, keluar'));
    expect(reminders.planned, isEmpty);
  });

  testWidgets('reminds every evening, once there is something recorded', (
    tester,
  ) async {
    final reminders = _FakeReminders();
    await _open(tester, _api([]), path: '/akun', reminders: reminders);
    expect((reminders.asked, reminders.daily), (0, null));

    await tester.pumpWidget(const SizedBox());
    await _open(
      tester,
      _api([], {
        'sync': [
          page(
            accounts: [walletJson('a', 'BRI')],
            categories: [categoryJson('m', 'Tagihan')],
            transactions: [transactionJson('t')],
          ),
        ],
      }),
      path: '/akun',
      reminders: reminders,
    );
    expect(reminders.asked, 1);
    final at = reminders.daily!;
    expect((at.hour, at.minute), (20, 15));
    expect(at.isAfter(DateTime.now()), isTrue);

    await _tap(tester, find.text('Ingatkan mencatat setiap malam'));
    expect((reminders.asked, reminders.daily), (1, null));
  });

  testWidgets('the calendar shows what comes round and which goals end', (
    tester,
  ) async {
    final now = DateTime.now();
    // The rule is due today and, says the server, comes back next month.
    final next = DateTime(now.year, now.month + 1, 15);
    final reply = (
      200,
      {
        'items': [
          {'recurring_id': 'r', 'date': apiDate(next)},
          {'recurring_id': 'gone', 'date': apiDate(next)},
        ],
      },
    );
    final api = _api(
      [recurringJson('r', due: _day(0))],
      {
        'sync': [
          page(
            accounts: [walletJson('a', 'BRI')],
            categories: [categoryJson('m', 'Tagihan')],
            recurring: [recurringJson('r', due: _day(0))],
            goals: [goalJson('g', 'Laptop', deadline: apiDate(next))],
            cursor: '1',
          ),
        ],
        'calendar': [
          (200, {'items': <Object>[]}),
          reply,
          offline,
        ],
      },
    );
    final handle = tester.ensureSemantics();
    await _open(tester, api);
    expect(
      find.bySemanticsLabel('${formatDate(now)}, hari ini, 1 rencana'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Bulan berikutnya'));
    await tester.pumpAndSettle();
    expect(api.to('calendar').last.queryParameters, {
      'from': apiDate(DateTime(now.year, now.month + 1)),
      'to': apiDate(DateTime(now.year, now.month + 2, 0)),
    });
    const nothing = 'Tidak ada jatuh tempo atau tenggat tujuan.';
    expect(tester.getSemantics(find.text(nothing)).label, nothing);
    await tester.tap(find.bySemanticsLabel('${formatDate(next)}, 2 rencana'));
    await tester.pumpAndSettle();
    expect(find.text('Tenggat tujuan'), findsOneWidget);

    // Without a connection it says what is missing.
    await tester.tap(find.byTooltip('Bulan berikutnya'));
    await tester.pumpAndSettle();
    expect(find.textContaining('hanya jatuh tempo terdekat'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('fits a small phone with large text', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(
      tester,
      _api([recurringJson('r', due: _day(0))]),
      textScale: 2,
      reminders: _FakeReminders(),
    );
    Future<void> check(String what) async {
      expect(tester.takeException(), isNull, reason: what);
      // Seven days across 360 px cannot be 48 each; 44 is the least of iOS.
      await expectLater(
        tester,
        meetsGuideline(
          what == 'list' ? iOSTapTargetGuideline : androidTapTargetGuideline,
        ),
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }

    await check('list');
    await _tap(tester, find.text('Internet rumah').first);
    await check('due');
    await tester.tapAt(const Offset(180, 4));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Tambah transaksi berulang'));
    await check('form');
    handle.dispose();
  });
}
