import 'dart:io';

import 'package:arta/app/amounts_tab.dart';
import 'package:arta/app/router.dart';
import 'package:arta/core/format.dart';
import 'package:arta/shared/amount_text.dart';
import 'package:arta/shared/display.dart';
import 'package:arta/shared/inputs.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'fakes.dart';

final _amount = RegExp(r'Rp\s?\d|\d\.\d{3}|\d{5,}|\d ?(?:rb|jt|juta)\b');

/// The first step of the 7 Tangga is the same for everyone, and so is the example
/// where one asks.
String _leak(String text) =>
    text.replaceAll('Rp10 juta', '').replaceAll('"kopi 18rb"', '');

/// Where the screens of a signed-in user are, with something to open. A new
/// screen has to be added here.
const _screens = {
  '/': '/',
  '/dompet': '/dompet',
  '/dompet/:id': '/dompet/a',
  '/transaksi': '/transaksi',
  '/transaksi/:id': '/transaksi/t1',
  '/ke-mana': '/ke-mana',
  '/ke-mana/:id': '/ke-mana/m',
  '/rencana': '/rencana',
  '/wawasan': '/wawasan',
  '/wawasan/50-30-20': '/wawasan/50-30-20',
  '/wawasan/7-tangga': '/wawasan/7-tangga',
  '/wawasan/rencana-alokasi': '/wawasan/rencana-alokasi',
  '/wawasan/simulator': '/wawasan/simulator',
  '/wawasan/insight': '/wawasan/insight',
  '/wawasan/insight/:range': '/wawasan/insight/month_2026-11-01_2026-11-30',
  '/tanya': '/tanya',
  '/tanya/:id': '/tanya/c1',
  '/akun/maxxing': '/akun/maxxing',
  '/akun/ingatan': '/akun/ingatan',
};

/// Without an amount of the user.
const _without = {
  '/masuk',
  '/daftar',
  '/lupa-password',
  '/menunggu',
  '/verifikasi',
  '/atur-ulang',
  '/privasi',
  '/kenalan',
  '/mulai',
  '/harga/:asset',
  '/akun',
  '/akun/kategori',
  '/akun/ai',
  '/akun/perangkat',
  '/akun/pengguna-baru',
};

Iterable<String> _paths(List<RouteBase> routes, [String above = '']) sync* {
  for (final route in routes) {
    if (route is GoRoute) {
      final path = route.path.startsWith('/') || above == '/'
          ? '/${route.path}'.replaceFirst('//', '/')
          : '$above/${route.path}';
      yield path;
      yield* _paths(route.routes, path);
    } else {
      yield* _paths(route.routes, above);
    }
  }
}

FakeApi _api() {
  final (status, json) = page(
    accounts: [
      walletJson('a', 'BRI'),
      walletJson('b', 'Tabungan', role: 'buffer'),
      debtJson('k', 'Kartu'),
    ],
    categories: [
      categoryJson('m', 'Makan'),
      categoryJson('g', 'Gaji', type: 'income', bucket: null),
    ],
    recurring: [
      recurringJson('r', due: '2026-12-01'),
      {
        ...recurringJson(
          's',
          type: 'income',
          amount: 5000000,
          merchant: 'Kantor',
          due: '2027-01-25',
        ),
        'category_id': 'g',
      },
    ],
    transactions: [
      transactionJson('t1', merchant: 'Warung', fee: 2500),
      transactionJson('t2', type: 'income', amount: 5000000, category: 'g'),
      transactionJson('t3', type: 'transfer', to: 'b', category: null),
    ],
    budgets: [budgetJson('u', category: 'm')],
    goals: [
      goalJson('l', 'Laptop', deadline: '2027-05-01'),
      goalJson('e', 'Dana darurat', kind: 'emergency', target: null),
    ],
    entries: [
      {
        'id': 'n',
        'version': 1,
        'goal_id': 'l',
        'transaction_id': null,
        'amount': 1500000,
        'occurred_on': '2026-12-05',
        'note': '',
        'deleted': false,
      },
    ],
    wishes: [
      {
        'id': 'w',
        'version': 1,
        'name': 'Sepeda',
        'price': 4000000,
        'current': 'Sepeda lama',
        'repair_cost': 250000,
        'reason': '',
        'wait_until': '2027-01-20',
        'status': 'waiting',
        'deleted': false,
      },
    ],
  );
  final insight = {
    'id': 'i1',
    'period': {'start': '2026-11-01', 'end': '2026-11-30'},
    'outdated': false,
    'created_at': '2026-12-02T03:00:00Z',
    'findings': [
      {
        'text': 'Makan memakai Rp1.500.000.',
        'name': 'Makan',
        'figure': 'kebutuhan, Rp1.500.000, 30% dari pemasukan',
      },
    ],
    'interpretation': 'Naik Rp300.000 dari sebelumnya.',
    'suggestions': ['Coba batasi di 1,2 juta.'],
    'limits': ['Ada 50rb yang belum tercatat.'],
  };
  Map<String, Object?> message(
    String id,
    String role,
    String content, [
    List<Object> drafts = const [],
    List<Object> citations = const [],
  ]) => {
    'id': id,
    'role': role,
    'content': content,
    'tools': <String>[],
    'citations': citations,
    'drafts': drafts,
    'memories': [
      if (drafts.isNotEmpty) ...[
        {
          'id': 'x1',
          'kind': 'fact',
          'content': 'Anda mengirim Rp400.000 ke rumah.',
          'amount': null,
        },
        {
          'id': 'x2',
          'kind': 'living_cost',
          'content': 'Biaya hidup sebulan',
          'amount': 720000,
        },
      ],
    ],
    'cut': false,
    'created_at': '2026-12-24T03:00:00Z',
  };
  return FakeApi({
    'refresh': [session(1)],
    'sync': [
      (
        status,
        {
          ...json! as Map<String, Object?>,
          'me': {
            ...profile(),
            'ai_enabled': true,
            'living_cost': 1500000,
            'income_note': 'Bonus 2 juta belum pasti.',
          },
        },
      ),
    ],
    'memories': [
      (
        200,
        {
          'items': [
            {
              'id': 'x9',
              'content': 'Anda menabung Rp300.000 sebulan.',
              'updated_at': '2026-12-24T03:00:00Z',
            },
          ],
        },
      ),
    ],
    'overview': [
      overviewReply(
        debt: 250000,
        income: 5000000,
        needs: (2500000, 50),
        wants: (1000000, 20),
        savings: (750000, 15),
        unallocated: (750000, 15),
        out: 40000,
        into: 15000,
        toReconcile: ['a'],
        budgets: [budgetFiguresJson('u', 1300000, 1500000)],
        goals: [
          goalFiguresJson('l', 1500000, periodsLeft: 5, perPeriod: 2100000),
          goalFiguresJson('e', 900000, target: 7500000),
        ],
        emergency: {
          'saved': 900000,
          'target': 7500000,
          'percent': 12,
          'multiplier': 3,
          'basis': 'expense',
          'average': 2500000,
          'periods': 2,
        },
        market: {
          'date': '2026-12-24',
          'usd': 18433,
          'gold_gram': 2161856,
          'btc': 873595869,
        },
        wishes: {
          'long_wait_from': 1000000,
          'cancelled_total': 650000,
          'waiting': [
            {'wish_id': 'w', 'percent': 80},
          ],
        },
      ),
    ],
    'health': [
      healthReply(
        surplus: (5000000, 3500000, 30),
        emergency: (900000, 2500000, 0.4),
        periods: 2,
        obligations: (350000, 5000000, 7),
        completeness: (55000, 1, 98),
      ),
    ],
    'benchmark': [
      benchmarkReply(
        income: 5000000,
        needs: (2500000, 50),
        wants: (1000000, 20),
        savings: (750000, 15),
        unallocated: (750000, 15),
        pieces: [('category', 'm', 'needs', 2500000, 50, 2200000)],
      ),
    ],
    'spending': [
      spendingReply([
        spendingPeriod(
          total: 3500000,
          previous: 3100000,
          pieces: [('category', 'm', 2500000, 71, 9, 2200000)],
          small: (50000, 310000, 14),
          often: [('Warung', 'm', 310000, 14)],
          unrecorded: 40000,
        ),
      ]),
    ],
    'ladder': [
      ladderReply(
        steps: {
          1: (true, false, (900000, 10000000, 9)),
          2: (true, false, (250000, 0, null)),
          3: (true, false, (900000, 7500000, 12)),
        },
        average: 2500000,
        periods: 2,
      ),
    ],
    'allocation': [
      allocationReply(
        income: (5000000, 'average', 1000000, 5000000),
        needs: (2500000, 50, 'recurring', 2400000, 2500000),
        wants: (1000000, 20, 'savings'),
        savings: (1500000, 30),
        rows: [
          ('savings', 'debt', 'installment', 'k', 200000, 250000),
          ('savings', 'buffer', 'first_step', null, 1300000, 9100000),
          ('wants', 'free', 'remainder', null, 1000000, 1000000),
        ],
        recorded: (900000, 300000, 100000),
        installmentsShort: 50000,
      ),
    ],
    'compounding': [
      compoundingReply(
        initial: 900000,
        monthly: 750000,
        inflationPercent: 3,
        rows: [(1, 9900000, 250000, 9800000), (2, 18900000, 990000, 18100000)],
      ),
    ],
    'insights': [
      (
        200,
        {
          'items': [
            {
              'period': {'start': '2026-11-01', 'end': '2026-11-30'},
              'insight': insight,
            },
          ],
        },
      ),
    ],
    'conversations': [
      (
        200,
        {
          'items': [
            {
              'id': 'c1',
              'title': 'kopi 18rb dan parkir 5000',
              'updated_at': '2026-12-24T03:00:00Z',
            },
          ],
        },
      ),
    ],
    'messages': [
      (
        200,
        {
          'items': [
            message('q1', 'user', 'kopi 18rb dan parkir 5000'),
            message(
              'a1',
              'assistant',
              'Kopi Rp18.000, sisa 1,5 juta.',
              [
                {
                  'id': 'd1',
                  'type': 'expense',
                  'amount': 18000,
                  'fee': 2500,
                  'account_id': 'a',
                  'to_account_id': null,
                  'category_id': 'm',
                  'occurred_on': '2026-12-24',
                  'merchant': '',
                  'note': 'kopi',
                  'suggested': <String>[],
                },
              ],
              [
                {
                  'n': 1,
                  'kind': 'note',
                  'source_id': 't',
                  'title': 'Catatan parkir 5000',
                  'text': 'Parkir Rp5.000',
                },
              ],
            ),
          ],
        },
      ),
    ],
  });
}

/// Everything that is written on the screen, which is taller than any page.
List<String> _written(WidgetTester tester) => [
  for (final text in tester.widgetList<RichText>(find.byType(RichText)))
    text.text.toPlainText(),
];

/// Everything that a screen reader gets to say.
List<String> _read(WidgetTester tester) {
  final all = <String>[];
  void visit(SemanticsNode node) {
    final data = node.getSemanticsData();
    all.addAll([data.label, data.value, data.hint, data.tooltip]);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(tester.getSemantics(find.byType(Navigator).first));
  return all;
}

void _expectHidden(WidgetTester tester, String where) {
  final written = _written(tester);
  expect(written, isNotEmpty);
  for (final text in written) {
    expect(_leak(text), isNot(matches(_amount)), reason: 'written on $where');
  }
  for (final text in _read(tester)) {
    expect(_leak(text), isNot(matches(_amount)), reason: 'read on $where');
    expect(text, isNot(contains('•')), reason: 'read on $where');
  }
}

Future<GoRouter> _open(
  WidgetTester tester, {
  FakeApi? api,
  MemoryHiddenAmountsStore? amounts,
  double width = 390,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 6000);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    artaWith(
      api ?? _api(),
      MemoryTokenStore('refresh-0', '1'),
      null,
      null,
      amounts,
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider);
}

void main() {
  setUp(() => amountsHidden = false);
  tearDown(() => amountsHidden = false);

  test('texts that somebody wrote lose their amounts, and nothing else', () {
    amountsHidden = true;
    for (final (text, masked) in [
      ('Makan Rp1.500.000, 30%.', 'Makan $amountMask, 30%.'),
      ('sisa Rp 1,5 juta di 2026', 'sisa $amountMask di 2026'),
      ('kopi 18rb, isi 50 ribu', 'kopi $amountMask, isi $amountMask'),
      ('parkir 5000 lalu 2000', 'parkir $amountMask lalu $amountMask'),
      ('total 1.250.000 ya', 'total $amountMask ya'),
      ('24 Des 2026, 14.05, 3 kali', '24 Des 2026, 14.05, 3 kali'),
      ('naik 12,5% dari 14 transaksi', 'naik 12,5% dari 14 transaksi'),
      ('sisa dua juta lima ratus ribu lagi', 'sisa $amountMask lagi'),
      ('Sejuta untuk servis', '$amountMask untuk servis'),
      ('satu koma lima juta', amountMask),
      ('dua dompet, sepuluh kali', 'dua dompet, sepuluh kali'),
      ('membantu dan sebelas ribuan', 'membantu dan sebelas ribuan'),
    ]) {
      expect(maskText(text), masked);
    }
    expect(maskText('Sisanya 25', isComing: true), 'Sisanya ');
    expect(maskText('Sisanya dua ratus', isComing: true), 'Sisanya ');
    expect(maskText('Sisanya Rp25.0', isComing: true), 'Sisanya $amountMask');
    expect(formatRupiah(5), formatRupiah(-123456789));
    expect(spoken(formatRupiah(5)), 'nominal disembunyikan');
    amountsHidden = false;
    expect(maskText('kopi 18rb'), 'kopi 18rb');
  });

  test('amounts become text in one place, and prices only on the market', () {
    final plain = RegExp(
      r'\bText\([^()]*(?:\([^()]*\)[^()]*)*?'
      r'\b(?:formatRupiah|formatCompact|signedAmount)\b',
    );
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final path = file.path.replaceAll(r'\', '/');
      if (path == 'lib/core/format.dart') continue;
      final code = file.readAsStringSync();
      expect(code, isNot(contains('NumberFormat.currency')), reason: path);
      expect(code, isNot(contains(plain)), reason: '$path: use AmountText');
      if (code.contains('formatPrice(') || code.contains('formatAxis(')) {
        expect(path, contains('market'));
      }
    }
  });

  testWidgets('no screen shows or reads an amount while they are hidden', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final amounts = MemoryHiddenAmountsStore();
    final router = await _open(tester, amounts: amounts);
    expect(_paths(router.configuration.routes).toSet(), {
      ..._screens.keys,
      ..._without,
    });

    // With the eye open there is something to hide.
    final shown = <String>{};
    for (final path in _screens.values) {
      router.go(path);
      await tester.pumpAndSettle();
      if (_written(tester).any((t) => _leak(t).contains(_amount))) {
        shown.add(path);
      }
    }
    expect(
      _screens.values.toSet().difference(shown),
      isEmpty,
      reason: 'screens without an amount in this test',
    );

    router.go('/');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sembunyikan nominal').first);
    await tester.pumpAndSettle();
    expect(amounts.hidden, isTrue);
    expect(find.text(amountMask), findsWidgets);
    expect(find.text('Rp18.433'), findsOneWidget); // Of the market.

    for (final path in _screens.values) {
      router.go(path);
      await tester.pumpAndSettle();
      for (final fold in find.byType(Fold).evaluate().toList()) {
        await tester.tap(
          find
              .descendant(
                of: find.byWidget(fold.widget),
                matching: find.byType(InkWell),
              )
              .first,
        );
        await tester.pumpAndSettle();
      }
      if (path != '/') _expectHidden(tester, path);
    }
    semantics.dispose();
  });

  testWidgets('nor does Beranda, apart from the market, or a sheet', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final api = _api();
    api.replies['overview'] = [
      (
        200,
        {
          ...api.replies['overview']!.single.$2! as Map<String, Object?>,
          'market': null,
        },
      ),
    ];
    final router = await _open(
      tester,
      api: api,
      amounts: MemoryHiddenAmountsStore(hidden: true),
    );
    _expectHidden(tester, '/');

    router.go('/rencana');
    await tester.pumpAndSettle();
    for (final row in [
      'Internet rumah',
      'Kantor',
      'Makan',
      'Laptop',
      'Dana darurat',
      'Sepeda',
    ]) {
      await tester.ensureVisible(find.text(row).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(row).first);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget, reason: row);
      _expectHidden(tester, 'the sheet of $row');
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await tester.pumpAndSettle();
    }
    semantics.dispose();
  });

  for (final width in [320.0, 390.0, 950.0, 1280.0]) {
    testWidgets('every screen has the tab, beside the amounts, $width wide', (
      tester,
    ) async {
      final router = await _open(tester, api: _api(), width: width);
      final tab = find.descendant(
        of: find.byType(AmountsTab),
        matching: find.byTooltip('Keluarkan tombol mata'),
      );
      for (final path in _screens.values) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(tab.hitTestable(), findsOneWidget, reason: path);
        for (final text in find.byType(AmountText).evaluate()) {
          if (!(text.widget as AmountText).text.contains(_amount)) continue;
          final box = text.renderObject! as RenderBox;
          final right = box.localToGlobal(box.size.topRight(Offset.zero)).dx;
          expect(
            right,
            lessThanOrEqualTo(width - AmountsTab.width),
            reason: '$path: ${(text.widget as AmountText).text}',
          );
        }
      }
      for (final path in ['/akun', '/akun/kategori', '/harga/emas']) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(tab, findsNothing, reason: path);
      }
    });
  }

  final eye = find.descendant(
    of: find.byType(AmountsTab),
    matching: find.byType(Tooltip),
  );
  Finder saying(String label) => find.descendant(
    of: find.byType(AmountsTab),
    matching: find.byTooltip(label),
  );

  /// A finger moves several times between two frames.
  Future<void> pull(WidgetTester tester, Offset by) async {
    final finger = await tester.startGesture(tester.getCenter(eye));
    for (var i = 0; i < 50; i++) {
      await finger.moveBy(by / 50);
    }
    await finger.up();
    await tester.pumpAndSettle();
  }

  /// Akun has none, so it is built anew after that.
  Future<void> leaveAndReturn(WidgetTester tester, GoRouter router) async {
    router.go('/akun');
    await tester.pumpAndSettle();
    expect(eye, findsNothing);
    router.go('/rencana');
    await tester.pumpAndSettle();
  }

  testWidgets('at the edge the eye moves up and down, and hides nothing', (
    tester,
  ) async {
    final router = await _open(tester);
    final before = tester.getTopLeft(eye);
    expect(before.dx, 390 - AmountsTab.width);
    await pull(tester, const Offset(0, -900));
    final after = tester.getTopLeft(eye);
    expect(after.dy, closeTo(before.dy - 900, 40));
    expect(after.dx, before.dx);

    await leaveAndReturn(tester, router);
    expect(tester.getTopLeft(eye).dy, closeTo(after.dy, 6));
    expect(tester.getTopLeft(eye).dx, before.dx);
    await tester.tap(eye);
    await tester.pumpAndSettle();
    expect(amountsHidden, isFalse);
    expect(saying('Sembunyikan nominal'), findsOneWidget);
  });

  testWidgets('floating it hides them, and thrown at the edge it rests', (
    tester,
  ) async {
    final router = await _open(tester);
    await pull(tester, const Offset(-200, -300));
    final out = tester.getTopLeft(eye);
    expect(out.dx, closeTo(390 - AmountsTab.width - 200, 40));

    await tester.tap(saying('Sembunyikan nominal'));
    await tester.pumpAndSettle();
    expect(amountsHidden, isTrue);
    expect(tester.getTopLeft(eye), out);
    await leaveAndReturn(tester, router);
    expect(tester.getTopLeft(eye).dx, closeTo(out.dx, 1));
    await tester.tap(saying('Tampilkan nominal'));
    await tester.pumpAndSettle();
    expect(amountsHidden, isFalse);

    // Slowly, it stays where it is let go.
    await tester.timedDrag(
      eye,
      const Offset(60, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(saying('Sembunyikan nominal'), findsOneWidget);
    await tester.fling(eye, const Offset(60, 0), 1500);
    await tester.pumpAndSettle();
    expect(saying('Keluarkan tombol mata'), findsOneWidget);
    expect(tester.getTopLeft(eye).dx, 390 - AmountsTab.width);

    // And without a throw, when it is brought all the way.
    await pull(tester, const Offset(-100, 0));
    expect(saying('Sembunyikan nominal'), findsOneWidget);
    await tester.timedDrag(
      eye,
      const Offset(150, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(saying('Keluarkan tombol mata'), findsOneWidget);
  });

  // Of so few points, the speed at the end can come out the wrong way around.
  for (final times in [
    [5, 10, 11],
    [10, 40, 41],
    [30, 40, 60],
    [1, 2, 30],
  ]) {
    testWidgets('a jerk to the left does not throw it, $times', (tester) async {
      await _open(tester);
      await tester.tap(eye);
      await tester.pumpAndSettle();
      final from = tester.getCenter(eye);
      Duration at(int i) => Duration(milliseconds: times[i]);
      final finger = await tester.startGesture(from);
      await finger.moveTo(from - const Offset(80, -40), timeStamp: at(0));
      await finger.moveTo(from - const Offset(160, -80), timeStamp: at(1));
      await finger.up(timeStamp: at(2));
      await tester.pumpAndSettle();
      expect(saying('Sembunyikan nominal'), findsOneWidget);
    });
  }

  testWidgets('a slow push that ends at the side of the screen docks it', (
    tester,
  ) async {
    await _open(tester);
    await tester.tap(eye);
    await tester.pumpAndSettle();
    final room = 389 - tester.getCenter(eye).dx;
    await tester.timedDrag(eye, Offset(room, 0), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(saying('Keluarkan tombol mata'), findsOneWidget);
  });

  // As the browser sent it: two moves, 1 and 17 ms after the finger came down.
  testWidgets('a throw of two moves docks it', (tester) async {
    await _open(tester);
    await tester.tap(eye);
    await tester.pumpAndSettle();
    await pull(tester, const Offset(-85, 0));
    final from = tester.getCenter(eye);
    final room = 384 - from.dx;
    final finger = await tester.startGesture(from);
    for (final (i, time) in [1, 17].indexed) {
      await finger.moveTo(
        from + Offset(room / 2 * (i + 1), 0),
        timeStamp: Duration(milliseconds: time),
      );
    }
    await finger.up(timeStamp: const Duration(milliseconds: 55));
    await tester.pumpAndSettle();
    expect(saying('Keluarkan tombol mata'), findsOneWidget);
  });

  testWidgets('Android does not go back on a pull at the eye', (tester) async {
    final rects = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('app.arta.finance/edge'),
      (call) async {
        rects.add(call.arguments);
        return null;
      },
    );
    await _open(tester);
    final tab = tester.getTopLeft(eye) & const Size(AmountsTab.width, 56);
    expect(rects.last, [
      for (final side in [tab.left, tab.top, tab.right, tab.bottom])
        side.round(),
    ]);
    await tester.tap(eye);
    await tester.pumpAndSettle();
    expect(rects.last, isEmpty);
  });

  testWidgets('comes back hidden, and shows them again', (tester) async {
    final amounts = MemoryHiddenAmountsStore();
    await _open(tester, amounts: amounts);
    expect(find.text('Rp9.876.000'), findsOneWidget);
    await tester.tap(find.byTooltip('Sembunyikan nominal').first);
    await tester.pumpAndSettle();
    expect(find.text('Rp9.876.000'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await _open(tester, amounts: amounts);
    expect(find.text('Rp9.876.000'), findsNothing);
    await tester.tap(find.byTooltip('Tampilkan nominal').first);
    await tester.pumpAndSettle();
    expect(find.text('Rp9.876.000'), findsOneWidget);
    expect(amounts.hidden, isFalse);
  });

  testWidgets('a field shows its amount only to who is typing', (tester) async {
    amountsHidden = true;
    final semantics = tester.ensureSemantics();
    final controller = TextEditingController(text: '750.000');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MoneyField(
            controller: controller,
            label: 'Nominal',
            main: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Color? ink() =>
        tester.widget<EditableText>(find.byType(EditableText)).style.color;
    expect(find.text(amountMask), findsOneWidget);
    expect(ink(), Colors.transparent);
    expect(_read(tester).join(), isNot(contains('750')));

    await tester.tap(find.byType(MoneyField));
    await tester.pumpAndSettle();
    expect(find.text(amountMask), findsNothing);
    expect(ink(), isNot(Colors.transparent));
    semantics.dispose();
  });
}
