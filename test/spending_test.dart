import 'package:arta/app/router.dart';
import 'package:arta/core/sync/local_row.dart';
import 'package:arta/features/categories/data/category.dart';
import 'package:arta/features/transactions/data/transaction.dart';
import 'package:arta/features/transactions/state/transaction_draft.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

final _december = spendingPeriod(
  total: 1000000,
  previous: 700000,
  pieces: [
    ('category', 'belanja', 600000, 60, 2, 200000),
    ('category', 'makan', 390000, 39, 14, 500000),
    ('fee', null, 10000, 1, 4, 0),
    ('category', 'hobi', 0, 0, 0, 90000),
  ],
  small: (50000, 310000, 15),
  often: [('Kopi Pagi', 'makan', 240000, 12), ('', 'makan', 30000, 3)],
  unrecorded: 20000,
);

FakeApi _api({
  Reply? spending,
  List<Map<String, Object?>> more = const [],
  List<Map<String, Object?>> budgets = const [],
}) => FakeApi({
  'refresh': [session(1)],
  'sync': [
    page(
      accounts: [walletJson('a', 'BCA')],
      categories: [
        categoryJson('makan', 'Makan & Minum'),
        categoryJson('hobi', 'Hobi', order: 2, bucket: 'wants'),
        categoryJson('belanja', 'Belanja', order: 3, bucket: 'wants'),
        ...more,
      ],
      transactions: [
        transactionJson('t1', category: 'belanja', merchant: 'Toko Baju'),
        transactionJson('t2', category: 'belanja', merchant: 'Toko Lampu'),
      ],
      budgets: budgets,
    ),
  ],
  'spending': [
    spending ?? spendingReply([_december]),
  ],
  // Rows stay on the device; what is sent does not matter here.
  'categories': [offline],
  't1': [offline],
  't2': [offline],
});

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/ke-mana',
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 3200);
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

void main() {
  testWidgets('names the largest on Beranda and opens from there', (
    tester,
  ) async {
    await _open(tester, _api(), path: '/');
    await tester.tap(
      find.text('Terbesar Belanja, Makan & Minum, Biaya admin dan bunga'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rp1.000.000'), findsOneWidget);
    expect(find.text('Rp600.000'), findsOneWidget);
    expect(find.text('2 kali · 60%\nSebelumnya Rp200.000'), findsOneWidget);
    expect(find.text('4 kali · 1%\nSebelumnya tidak ada'), findsOneWidget);
    expect(find.text('Sebelumnya Rp90.000'), findsOneWidget);
    expect(
      find.text(
        '15 pengeluaran, masing-masing paling besar Rp50.000. '
        'Jumlahnya Rp310.000.',
      ),
      findsOneWidget,
    );
    expect(find.text('Kopi Pagi'), findsOneWidget);
    expect(find.text('12 kali · Makan & Minum'), findsOneWidget);
    expect(find.text('3 kali · tanpa nama tempat'), findsOneWidget);
    expect(find.text('Rp20.000'), findsOneWidget);
  });

  testWidgets('begins with the last period while this one is empty', (
    tester,
  ) async {
    final november = spendingPeriod(
      month: 11,
      total: 390000,
      pieces: [('category', 'makan', 390000, 100, 1, null)],
    );
    await _open(
      tester,
      _api(
        spending: spendingReply([spendingPeriod(previous: 390000), november]),
      ),
    );
    expect(find.text('Menurut kategori'), findsOneWidget);
    await tester.tap(find.text('Periode ini'));
    await tester.pumpAndSettle();
    expect(find.text('Menurut kategori'), findsNothing);
    expect(find.text('Rp0'), findsOneWidget);
  });

  testWidgets('splits Belanja, moves what is picked and can undo it', (
    tester,
  ) async {
    await _open(tester, _api(budgets: [budgetJson('b', category: 'belanja')]));
    expect(find.text('Pecah Belanja?'), findsOneWidget);
    expect(find.textContaining('Anggaran Belanja'), findsOneWidget);
    await tester.tap(find.text('Pecah'));
    await tester.pumpAndSettle();

    // Nothing moved by itself.
    expect(find.text('Toko Baju'), findsOneWidget);
    expect(find.text('Toko Lampu'), findsOneWidget);
    await tester.tap(find.text('Toko Baju'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pindahkan 1 transaksi'));
    await tester.pumpAndSettle();
    expect(find.text('Rumah dan Perabot'), findsOneWidget);
    await tester.tap(find.text('Pakaian dan Aksesori'));
    await tester.pumpAndSettle();
    expect(find.text('Toko Baju'), findsNothing);
    expect(find.text('Toko Lampu'), findsOneWidget);

    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(find.text('Toko Baju'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Pecah Belanja?'), findsNothing);
  });

  testWidgets('does not offer the split again after a no', (tester) async {
    await _open(tester, _api());
    await tester.tap(find.text('Tidak perlu'));
    await tester.pumpAndSettle();
    expect(find.text('Pecah Belanja?'), findsNothing);
  });

  testWidgets('does not offer the split to who has the parts', (tester) async {
    await _open(
      tester,
      _api(more: [categoryJson('g', 'Gadget & Elektronik', order: 4)]),
    );
    expect(find.text('Menurut kategori'), findsOneWidget);
    expect(find.text('Pecah Belanja?'), findsNothing);
  });

  testWidgets('says how to begin when there is nothing', (tester) async {
    await _open(tester, _api(spending: spendingReply()));
    expect(find.textContaining('Belum ada pengeluaran'), findsOneWidget);
    await tester.tap(find.text('Catat pengeluaran'));
    await tester.pumpAndSettle();
    expect(find.text('Nominal'), findsOneWidget);
  });

  testWidgets('a server without it does not break the sync', (tester) async {
    await _open(
      tester,
      _api(spending: failure(404, 'not_found', 'Alamat tidak ditemukan.')),
    );
    expect(find.textContaining('belum tersedia dari server'), findsOneWidget);
    expect(find.textContaining('Tersinkron'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    final handle = tester.ensureSemantics();
    for (final path in ['/', '/ke-mana', '/ke-mana/belanja']) {
      await _open(tester, _api(), path: path, textScale: 2);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.pumpWidget(const SizedBox());
    }
    handle.dispose();
  });

  test('puts what is used most first and leaves the rest in place', () {
    LocalRow row(Map<String, Object?> json) => LocalRow(
      id: json['id']! as String,
      data: json,
      server: json,
      mark: SyncMark.synced,
    );
    final categories = [
      for (final id in ['a', 'b', 'c', 'd', 'e', 'f'])
        Category(row(categoryJson(id, id))),
    ];
    Transaction used(String category, String at) =>
        Transaction(row(transactionJson(at, category: category, at: at)));
    final sorted = frequentFirst(categories, [
      used('e', '2026-12-20T05:00:00Z'),
      used('e', '2026-12-19T05:00:00Z'),
      used('c', '2026-12-18T05:00:00Z'),
      used('b', '2026-12-17T05:00:00Z'),
      used('f', '2026-01-01T05:00:00Z'),
    ], DateTime(2026, 12, 26));
    expect(sorted.map((c) => c.id), ['e', 'b', 'c', 'a', 'd', 'f']);
  });
}
