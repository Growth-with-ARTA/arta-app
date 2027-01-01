import 'package:arta/app/router.dart';
import 'package:arta/core/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

Reply _sync({
  List<Map<String, Object?>> budgets = const [],
  List<Map<String, Object?>> goals = const [],
  List<Map<String, Object?>> entries = const [],
  List<Map<String, Object?>> transactions = const [],
  String cursor = '1',
}) => page(
  accounts: [
    walletJson('a', 'BRI'),
    walletJson('b', 'Kantong laptop', role: 'goal'),
  ],
  categories: [
    categoryJson('m', 'Makan & Minum'),
    categoryJson('h', 'Hiburan', bucket: 'wants', order: 2),
    categoryJson('g', 'Gaji', type: 'income', bucket: null),
  ],
  budgets: budgets,
  goals: goals,
  entries: entries,
  transactions: transactions,
  cursor: cursor,
);

FakeApi _api(Reply sync, [Map<String, List<Reply>> replies = const {}]) =>
    FakeApi({
      'refresh': [session(1)],
      'sync': [sync],
      ...replies,
    });

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/rencana',
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(textScale == 1 ? 390 : 360, 1800);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(artaWith(api, MemoryTokenStore('refresh-0', '1')));
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider)
      .go(path);
  await tester.pumpAndSettle();
}

Finder _button(String label) => find.widgetWithText(FilledButton, label);
Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Map<String, Object?> _body(FakeApi api, String name) =>
    ({...api.to(name).last.data as Map}..remove('id')).cast<String, Object?>();

void main() {
  testWidgets('shows how each budget is doing, in words', (tester) async {
    final api = _api(
      _sync(
        budgets: [
          budgetJson('m1', category: 'm', amount: 1000000),
          budgetJson('h1', category: 'h', amount: 200000),
          budgetJson('t'),
        ],
      ),
      {
        'overview': [
          overviewReply(
            budgets: [
              budgetFiguresJson('t', 1060000, 1500000),
              budgetFiguresJson('m1', 830000, 1000000),
              budgetFiguresJson('h1', 230000, 200000),
            ],
          ),
        ],
      },
    );
    await _open(tester, api);
    expect(find.text('Aman, sisa Rp440.000'), findsOneWidget);
    expect(find.text('Hampir habis, sisa Rp170.000'), findsOneWidget);
    expect(find.text('Melebihi Rp30.000'), findsOneWidget);
    expect(find.text('Rp230.000 dari Rp200.000'), findsOneWidget);
    // All spending first, then as the categories are ordered.
    final tops = [
      for (final title in ['Semua pengeluaran', 'Makan & Minum', 'Hiburan'])
        tester.getTopLeft(find.text(title)).dy,
    ];
    expect(tops, [...tops]..sort());

    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider)
        .go('/');
    await tester.pumpAndSettle();
    expect(find.text('Melebihi anggaran'), findsOneWidget);
    expect(find.text('Hiburan'), findsOneWidget);
    expect(find.text('Makan & Minum'), findsNothing);
  });

  testWidgets('makes, changes and deletes a budget without a connection', (
    tester,
  ) async {
    final api = _api(_sync(budgets: [budgetJson('t')]), {
      'budgets': [offline],
      'PATCH t': [offline],
    });
    await _open(tester, api);
    await _tap(tester, find.text('Tambah anggaran'));
    // There is one for all spending already.
    expect(find.text('Semua pengeluaran'), findsOneWidget);
    expect(find.text('Gaji'), findsNothing);
    await tester.enterText(_field('Batas per periode'), '750000');
    await _tap(tester, _button('Simpan'));
    expect(find.text('Pilih kategorinya.'), findsOneWidget);
    await _tap(tester, find.text('Hiburan'));
    await _tap(tester, _button('Simpan'));
    expect(_body(api, 'budgets'), {'category_id': 'h', 'amount': 750000});
    expect(find.text('Menunggu sinkron'), findsWidgets);

    api.replies['budgets'] = [(200, budgetJson('x', category: 'h'))];
    await _tap(tester, find.text('Semua pengeluaran'));
    await _tap(tester, _button('Ubah'));
    await tester.enterText(_field('Batas per periode'), '2000000');
    await _tap(tester, _button('Simpan'));
    expect(_body(api, 't'), {'amount': 2000000, 'version': 1});
    await _tap(tester, find.text('Semua pengeluaran'));
    await _tap(tester, _button('Hapus'));
    expect(find.text('Semua pengeluaran'), findsNothing);
    await _tap(tester, find.text('Urungkan'));
    expect(find.text('Semua pengeluaran'), findsOneWidget);
  });

  testWidgets('a server without budgets and goals is no reason to fail', (
    tester,
  ) async {
    final (status, json) = overviewReply();
    final (_, sync) = _sync();
    await _open(
      tester,
      _api(
        (
          200,
          {...sync! as Map}
            ..remove('budgets')
            ..remove('goals')
            ..remove('goal_entries'),
        ),
        {
          'overview': [
            (
              status,
              {...json! as Map}
                ..remove('budgets')
                ..remove('goals')
                ..remove('emergency'),
            ),
          ],
        },
      ),
    );
    expect(_button('Tambah anggaran'), findsOneWidget);
    expect(_button('Tambah tujuan'), findsOneWidget);
  });

  testWidgets('makes a goal, and lists them as the server orders them', (
    tester,
  ) async {
    final api = _api(
      _sync(
        goals: [
          goalJson('k', 'Liburan', priority: 3),
          goalJson('l', 'Laptop', deadline: '2027-06-30'),
          goalJson('s', 'Kursus', status: 'archived'),
        ],
      ),
      {
        'overview': [
          overviewReply(
            goals: [
              goalFiguresJson('l', 3000000, periodsLeft: 7, perPeriod: 1285715),
              goalFiguresJson('k', 12000000),
            ],
          ),
        ],
        'goals': [offline],
      },
    );
    await _open(tester, api);
    expect(
      tester.getTopLeft(find.text('Laptop')).dy,
      lessThan(tester.getTopLeft(find.text('Liburan')).dy),
    );
    expect(
      find.text('Penting · Rp3.000.000 dari Rp12.000.000'),
      findsOneWidget,
    );
    expect(
      find.text('Estimasi Rp1.285.715 per periode sampai 30 Jun 2027'),
      findsOneWidget,
    );
    expect(find.text('Sudah terkumpul'), findsOneWidget);
    expect(find.text('Kursus'), findsNothing);
    await _tap(tester, find.text('Arsip tujuan'));
    expect(find.text('Kursus'), findsOneWidget);

    await _tap(tester, find.text('Tambah tujuan'));
    await _tap(tester, _button('Simpan'));
    expect(find.text('Isi nama tujuannya.'), findsOneWidget);
    expect(find.text('Isi targetnya.'), findsOneWidget);
    await tester.enterText(_field('Nama'), 'Sertifikasi');
    await tester.enterText(_field('Target'), '4000000');
    await _tap(tester, _button('Simpan'));
    expect(_body(api, 'goals'), {
      'name': 'Sertifikasi',
      'target_amount': 4000000,
      'priority': 2,
      'kind': 'general',
    });
  });

  testWidgets('takes a deadline away, and changes only what changed', (
    tester,
  ) async {
    final goal = goalJson('l', 'Laptop', deadline: '2027-06-30');
    final api = _api(_sync(goals: [goal]), {
      'PATCH l': [
        (200, {...goal, 'version': 2, 'deadline': null, 'status': 'paused'}),
      ],
    });
    await _open(tester, api);
    await _tap(tester, find.text('Laptop'));
    await _tap(tester, _button('Ubah'));
    await _tap(tester, find.byTooltip('Hapus tanggal'));
    await _tap(tester, find.text('Ditunda'));
    await _tap(tester, _button('Simpan'));
    expect(_body(api, 'l'), {'deadline': '', 'status': 'paused', 'version': 1});
  });

  testWidgets('says what a goal is for and what is used now', (tester) async {
    final goal = goalJson(
      't',
      'Tablet',
      purpose: 'Belajar',
      current: 'HP lama',
    );
    final api = _api(_sync(goals: [goal]), {
      'goals': [(201, goalJson('m', 'Motor'))],
      'PATCH t': [offline],
    });
    await _open(tester, api);
    await _tap(tester, find.text('Tambah tujuan'));
    await tester.enterText(_field('Nama'), 'Motor');
    await tester.enterText(_field('Target'), '20000000');
    await tester.enterText(_field('Untuk apa, opsional'), ' Berangkat kerja ');
    await tester.enterText(
      _field('Yang dipakai sekarang, opsional'),
      'Belum punya',
    );
    await _tap(tester, _button('Simpan'));
    final made = _body(api, 'goals');
    expect(
      (made['purpose'], made['current']),
      ('Berangkat kerja', 'Belum punya'),
    );

    await _tap(tester, find.text('Tablet'));
    expect(find.text('HP lama'), findsOneWidget);
    await _tap(tester, _button('Ubah'));
    await tester.enterText(_field('Yang dipakai sekarang, opsional'), '');
    await _tap(tester, _button('Simpan'));
    expect(_body(api, 't'), {'current': '', 'version': 1});
  });

  testWidgets('puts money aside, with and without moving it', (tester) async {
    final api = _api(_sync(goals: [goalJson('l', 'Laptop')]), {
      'overview': [
        overviewReply(goals: [goalFiguresJson('l', 0)]),
      ],
      'goal-entries': [offline],
      'transactions': [offline],
    });
    await _open(tester, api);
    await _tap(tester, find.text('Laptop'));
    await _tap(tester, _button('Tambah uang'));
    await tester.enterText(_field('Nominal'), '500000');
    await _tap(tester, _button('Sisihkan saja'));
    expect(_body(api, 'goal-entries'), {
      'goal_id': 'l',
      'amount': 500000,
      'occurred_on': apiDate(DateTime.now()),
    });
    // The goal itself is fine; the entry waits.
    expect(find.text('Menunggu sinkron'), findsWidgets);

    api.replies['goal-entries'] = [
      (
        200,
        {
          'id': 'e',
          'version': 1,
          'goal_id': 'l',
          'amount': 500000,
          'transaction_id': null,
          'occurred_on': '2026-12-24',
          'note': '',
          'deleted': false,
        },
      ),
    ];
    api.replies['transactions'] = [
      (201, transactionJson('t', type: 'transfer', to: 'b', category: null)),
    ];
    await _tap(tester, find.text('Laptop'));
    await _tap(tester, _button('Pakai uangnya'));
    await tester.enterText(_field('Nominal'), '200000');
    await _tap(tester, _button('Catat transaksinya'));
    expect(find.text('Pemasukan'), findsNothing);
    await _tap(tester, find.text('Makan & Minum'));
    await _tap(tester, _button('Simpan'));
    final spent = api.to('transactions').last.data as Map;
    expect((spent['type'], spent['amount']), ('expense', 200000));
    final used = _body(api, 'goal-entries');
    expect(used['amount'], -200000);
    expect(used['transaction_id'], spent['id']);

    await _tap(tester, find.text('Laptop'));
    await _tap(tester, _button('Tambah uang'));
    await tester.enterText(_field('Nominal'), '300000');
    await _tap(tester, _button('Pindahkan uang'));
    await _tap(tester, find.text('Kantong laptop'));
    await _tap(tester, _button('Simpan'));
    final moved = api.to('transactions').last.data as Map;
    expect((moved['type'], moved['to_account_id']), ('transfer', 'b'));
    expect(_body(api, 'goal-entries')['amount'], 300000);
  });

  testWidgets('leaves out the entry of a deleted transaction', (tester) async {
    Map<String, Object?> entry(String id, int amount, String? transaction) => {
      'id': id,
      'version': 1,
      'goal_id': 'l',
      'amount': amount,
      'transaction_id': transaction,
      'occurred_on': '2026-12-20',
      'note': '',
      'deleted': false,
    };
    final api = _api(
      _sync(
        goals: [goalJson('l', 'Laptop')],
        entries: [entry('e', 500000, 't'), entry('f', 250000, null)],
        transactions: [transactionJson('t', amount: 500000, deleted: true)],
      ),
      {
        'PATCH f': [
          (200, {...entry('f', 250000, null), 'version': 2, 'deleted': true}),
        ],
      },
    );
    await _open(tester, api);
    await _tap(tester, find.text('Laptop'));
    expect(find.text('+Rp250.000'), findsOneWidget);
    expect(find.text('+Rp500.000'), findsNothing);
    await _tap(tester, find.byTooltip('Hapus +Rp250.000'));
    expect(_body(api, 'f'), {'deleted': true, 'version': 1});
    expect(find.text('Riwayat'), findsNothing);
  });

  testWidgets('puts a goal first within its priority', (tester) async {
    final api = _api(
      _sync(goals: [goalJson('l', 'Laptop'), goalJson('k', 'Kursus')]),
      {
        'overview': [
          overviewReply(
            goals: [goalFiguresJson('l', 0), goalFiguresJson('k', 0)],
          ),
        ],
        'order': [offline, (204, null)],
      },
    );
    await _open(tester, api);
    await _tap(tester, find.text('Laptop'));
    expect(_button('Dahulukan'), findsNothing);
    await tester.tapAt(const Offset(195, 4));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Kursus'));
    await _tap(tester, _button('Dahulukan'));
    expect(find.textContaining('Tidak bisa tersambung'), findsWidgets);
    api.replies['overview'] = [
      overviewReply(goals: [goalFiguresJson('k', 0), goalFiguresJson('l', 0)]),
    ];
    await _tap(tester, find.text('Kursus'));
    await _tap(tester, _button('Dahulukan'));
    expect(api.to('order').last.data, {
      'ids': ['k', 'l'],
    });
    expect(
      tester.getTopLeft(find.text('Kursus')).dy,
      lessThan(tester.getTopLeft(find.text('Laptop')).dy),
    );
  });

  testWidgets('asks about the family before the emergency fund', (
    tester,
  ) async {
    final fund = goalJson(
      'd',
      'Dana darurat',
      kind: 'emergency',
      target: null,
      priority: 1,
    );
    final api = _api(_sync(), {
      'me': [
        offline,
        (200, {...profile(), 'marital_status': 'married'}),
      ],
      'goals': [(201, fund)],
    });
    await _open(tester, api);
    await _tap(tester, _button('Siapkan dana darurat'));
    await _tap(tester, find.text('Menikah'));
    await _tap(tester, find.text('Berencana'));
    await _tap(tester, _button('Simpan'));
    // Nothing starts before the answers are there.
    expect(find.textContaining('Tidak bisa tersambung'), findsWidgets);
    expect(api.to('goals'), isEmpty);

    api.replies['sync'] = [
      _sync(goals: [fund], cursor: '2'),
    ];
    api.replies['overview'] = [
      overviewReply(
        goals: [goalFiguresJson('d', 0, target: null)],
        emergency: {
          'multiplier': 4,
          'basis': 'expense',
          'average': null,
          'periods': 0,
        },
      ),
    ];
    await _tap(tester, _button('Simpan'));
    expect(api.to('me').last.data, {
      'marital_status': 'married',
      'has_children': false,
      'plans_children': true,
      'employment': '',
      'emergency_basis': 'expense',
      'emergency_multiplier': 0,
    });
    expect(_body(api, 'goals'), {'name': 'Dana darurat', 'kind': 'emergency'});
    expect(find.text('Target belum bisa dihitung'), findsOneWidget);
    expect(find.text('Siapkan dana darurat'), findsNothing);

    await _tap(tester, find.text('Dana darurat'));
    expect(find.textContaining('Isi biaya hidup sebulan dulu'), findsOneWidget);
    expect(_button('Isi biaya hidup'), findsOneWidget);
    expect(find.textContaining('dihitung untuk tangga 1'), findsOneWidget);
    expect(_button('Tambah uang'), findsNothing);
    await _tap(tester, _button('Buat dompet dana darurat'));
    expect(
      find.text('Hanya untuk keadaan yang tidak terduga.'),
      findsOneWidget,
    );
  });

  testWidgets('says when the average is about too few periods', (tester) async {
    await _open(
      tester,
      _api(
        _sync(
          goals: [
            goalJson('d', 'Dana darurat', kind: 'emergency', target: null),
          ],
        ),
        {
          'overview': [
            overviewReply(
              goals: [goalFiguresJson('d', 2500000, target: 10000000)],
              emergency: {
                'multiplier': 4,
                'basis': 'expense',
                'average': 2500000,
                'periods': 2,
              },
            ),
          ],
        },
      ),
    );
    await _tap(tester, find.text('Dana darurat'));
    expect(
      find.textContaining('4 kali rata-rata kebutuhan Rp2.500.000'),
      findsOneWidget,
    );
    expect(find.textContaining('baru 2 dari 3 periode'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(
      tester,
      _api(
        _sync(
          budgets: [budgetJson('m1', category: 'm', amount: 999999999999)],
          goals: [
            goalJson('l', 'Laptop kerja dan perlengkapannya'),
            goalJson('d', 'Dana darurat', kind: 'emergency', target: null),
          ],
        ),
        {
          'overview': [
            overviewReply(
              budgets: [budgetFiguresJson('m1', 1000000000000, 999999999999)],
              goals: [
                goalFiguresJson('d', 0, target: null),
                goalFiguresJson('l', 11999999, periodsLeft: 0),
              ],
            ),
          ],
        },
      ),
      textScale: 2,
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

    Future<void> close() async {
      Navigator.of(
        tester.element(find.byType(BottomSheet)),
        rootNavigator: true,
      ).pop();
      await tester.pumpAndSettle();
    }

    await check('list');
    for (final (open, inside) in [
      ('Makan & Minum', 'Ubah'),
      ('Laptop kerja dan perlengkapannya', 'Ubah'),
      ('Laptop kerja dan perlengkapannya', 'Tambah uang'),
      ('Dana darurat', 'Ubah'),
    ]) {
      await _tap(tester, find.text(open).first);
      await check(open);
      await _tap(tester, _button(inside));
      await check('$open: $inside');
      await close();
    }
    for (final add in ['Tambah anggaran', 'Tambah tujuan']) {
      await _tap(tester, find.text(add));
      await check(add);
      await close();
    }
    handle.dispose();
  });
}
