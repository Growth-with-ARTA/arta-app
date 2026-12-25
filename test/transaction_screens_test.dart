import 'package:arta/app/router.dart';
import 'package:arta/core/format.dart';
import 'package:arta/core/row_type.dart';
import 'package:arta/core/sync/row_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

FakeApi _api([
  Map<String, List<Reply>> replies = const {},
  List<Map<String, Object?>> transactions = const [],
]) => FakeApi({
  'refresh': [session(1)],
  'sync': [
    page(
      accounts: [
        walletJson('a', 'BRI'),
        walletJson('b', 'GoPay', kind: 'ewallet', balance: 50000),
        debtJson('k', 'Kartu biru'),
      ],
      categories: [
        categoryJson('m', 'Makan & Minum'),
        categoryJson('g', 'Gaji', type: 'income', bucket: null),
      ],
      transactions: transactions,
    ),
  ],
  ...replies,
});

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/transaksi',
  double width = 390,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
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
  if (Scrollable.maybeOf(tester.element(finder)) != null) {
    // In the middle, away from the pill at the bottom.
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
  }
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Map<Object?, Object?> _body(FakeApi api, String name) =>
    {...api.to(name).last.data as Map}
      ..removeWhere((key, _) => key == 'id' || key == 'occurred_at');

void main() {
  testWidgets('records an expense in three steps, without a connection', (
    tester,
  ) async {
    final api = _api({
      'transactions': [offline],
    });
    await _open(tester, api, path: '/');
    expect(find.byTooltip('Catat'), findsNothing); // only in Transaksi
    await _tap(tester, find.bySemanticsLabel('Transaksi'));
    await _tap(tester, find.byTooltip('Catat'));
    await tester.enterText(_field('Nominal'), '25000');
    await _tap(tester, find.text('Makan & Minum'));
    await _tap(tester, _button('Simpan'));
    expect(_body(api, 'transactions'), {
      'type': 'expense',
      'account_id': 'a',
      'category_id': 'm',
      'amount': 25000,
      'fee': 0,
      'merchant': '',
      'note': '',
    });
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('−Rp25.000'), findsOneWidget);
    expect(find.text('Menunggu sinkron'), findsOneWidget);
    await _tap(tester, find.text('Urungkan'));
    expect(find.text('−Rp25.000'), findsNothing);
  });

  testWidgets('explains what is missing', (tester) async {
    final api = _api();
    await _open(tester, api);
    await _tap(tester, find.byTooltip('Catat'));
    await _tap(tester, _button('Simpan'));
    expect(find.text('Isi nominalnya.'), findsOneWidget);
    expect(find.text('Pilih kategorinya.'), findsOneWidget);
    expect(api.to('transactions'), isEmpty);
  });

  testWidgets('takes the fee out of the amount, and shows both sides', (
    tester,
  ) async {
    final api = _api({
      'transactions': [offline],
    });
    await _open(tester, api);
    await _tap(tester, find.byTooltip('Catat'));
    await _tap(tester, find.text('Transfer'));
    await tester.enterText(_field('Nominal'), '100000');
    await _tap(tester, find.text('GoPay'));
    await tester.enterText(_field('Biaya admin, opsional'), '1000');
    await tester.pumpAndSettle();
    expect(
      find.text('Keluar dari BRI Rp101.000, masuk ke GoPay Rp100.000.'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Dipotong dari nominal'));
    expect(
      find.text('Keluar dari BRI Rp100.000, masuk ke GoPay Rp99.000.'),
      findsOneWidget,
    );
    await _tap(tester, _button('Simpan'));
    expect(_body(api, 'transactions'), {
      'type': 'transfer',
      'account_id': 'a',
      'to_account_id': 'b',
      'amount': 99000,
      'fee': 1000,
      'merchant': '',
      'note': '',
    });
  });

  testWidgets('a fee does not follow to another type', (tester) async {
    final api = _api({
      'transactions': [offline],
    });
    await _open(tester, api);
    await _tap(tester, find.byTooltip('Catat'));
    await _tap(tester, find.text('Transfer'));
    await tester.enterText(_field('Biaya admin, opsional'), '1000');
    await _tap(tester, find.text('Pengeluaran'));
    await tester.enterText(_field('Nominal'), '5000');
    await _tap(tester, find.text('Makan & Minum'));
    await _tap(tester, _button('Simpan'));
    expect(_body(api, 'transactions')['fee'], 0);
  });

  testWidgets('searches and filters', (tester) async {
    await _open(
      tester,
      _api({}, [
        transactionJson('1', merchant: 'Warung Sari', note: 'nasi'),
        transactionJson('2', type: 'income', category: 'g', amount: 5000000),
        transactionJson(
          '3',
          type: 'transfer',
          to: 'b',
          category: null,
          at: '2026-11-20T05:00:00Z',
        ),
        transactionJson('4', merchant: 'Sudah dihapus', deleted: true),
        // Its wallet comes with a later page.
        transactionJson('5', account: 'z', merchant: 'Toko'),
      ]),
    );
    expect(find.text('Sudah dihapus'), findsNothing);
    expect(find.text('+Rp5.000.000'), findsOneWidget);
    expect(find.text('BRI → GoPay'), findsOneWidget);
    expect(find.text('Makan & Minum · Dompet'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Cari transaksi'),
      'NASI',
    );
    await tester.pumpAndSettle();
    expect(find.text('Warung Sari'), findsOneWidget);
    expect(find.text('Gaji'), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextField, 'Cari transaksi'),
      'x',
    );
    await tester.pumpAndSettle();
    await _tap(tester, _button('Hapus filter'));
    expect(find.text('Gaji'), findsOneWidget);

    await _tap(tester, find.byTooltip('Filter'));
    await _tap(tester, find.text('Periode ini'));
    await _tap(tester, _button('Lihat 3 transaksi'));
    expect(find.text('BRI → GoPay'), findsNothing);
    await _tap(tester, find.bySemanticsLabel('Hapus filter Periode ini'));
    expect(find.text('BRI → GoPay'), findsOneWidget);
  });

  testWidgets('changes, deletes and brings back', (tester) async {
    final api = _api(
      {
        'PATCH t': [
          (200, transactionJson('t', version: 2, amount: 30000)),
          (200, transactionJson('t', version: 3, amount: 30000, deleted: true)),
          (200, transactionJson('t', version: 4, amount: 30000)),
        ],
      },
      [transactionJson('t', merchant: 'Warung')],
    );
    await _open(tester, api, path: '/transaksi/t');
    await _tap(tester, _button('Ubah'));
    await tester.enterText(_field('Nominal'), '30000');
    await _tap(tester, _button('Simpan'));
    await _tap(tester, _button('Hapus'));
    expect(find.textContaining('Belum ada catatan'), findsOneWidget);
    await _tap(tester, find.text('Urungkan'));
    expect(find.text('−Rp30.000'), findsOneWidget);
    expect(api.to('t').map((r) => r.data), [
      {'amount': 30000, 'version': 1},
      {'deleted': true, 'version': 2},
      {'deleted': false, 'version': 3},
    ]);
  });

  testWidgets('keeps the balance out of it when asked to', (tester) async {
    final api = _api(
      {
        'PATCH t': [(200, transactionJson('t', version: 2, skipBalance: true))],
      },
      [transactionJson('t', merchant: 'Warung')],
    );
    await _open(tester, api, path: '/transaksi/t');
    await _tap(tester, _button('Ubah'));
    await _tap(tester, find.text('Saldo tetap'));
    await _tap(tester, _button('Simpan'));
    expect(api.to('t').single.data, {'skip_balance': true, 'version': 1});
    expect(find.text('Tidak diubah'), findsOneWidget);
  });

  testWidgets('a deletion that met a change can still be decided', (
    tester,
  ) async {
    final api = _api(
      {
        'PATCH t': [
          conflict(transactionJson('t', version: 2, amount: 7000)),
          (200, transactionJson('t', version: 3, deleted: true)),
        ],
      },
      [transactionJson('t')],
    );
    await _open(tester, api, path: '/transaksi/t');
    await _tap(tester, _button('Hapus'));
    await _tap(
      tester,
      find.bySemanticsLabel(RegExp('1 perubahan perlu Anda cek')),
    );
    await _tap(tester, _button('Pakai yang di sini'));
    expect(api.to('t').last.data, {'deleted': true, 'version': 2});
  });

  testWidgets('shows the list beside the detail on a wide screen', (
    tester,
  ) async {
    await _open(
      tester,
      _api({}, [
        transactionJson('t', merchant: 'Warung'),
        transactionJson('s', merchant: 'Toko'),
      ]),
      width: 1280,
    );
    expect(_button('Ubah'), findsOneWidget);
    expect(find.bySemanticsLabel('Catat'), findsOneWidget);
    await _tap(tester, find.text('Toko').first);
    expect(find.text('Toko'), findsNWidgets(3)); // row, title and fact
  });

  group('compares a balance', () {
    Reply answer(int status, int recorded, int actual) => (
      status,
      {
        'recorded_balance': recorded,
        'actual_balance': actual,
        'difference': actual - recorded,
        'reconciled_at': null,
        'adjustment_id': null,
      },
    );

    testWidgets('and records part of the difference first', (tester) async {
      final api = _api({
        'reconcile': [
          answer(200, 1500000, 1480000),
          answer(200, 1485000, 1480000),
          conflict(walletJson('a', 'BRI')),
          answer(200, 1486000, 1480000),
          answer(201, 1486000, 1480000),
        ],
        'transactions': [(201, transactionJson('n', amount: 15000))],
      });
      await _open(tester, api, path: '/dompet/a');
      expect(find.text('Belum pernah'), findsOneWidget);
      await _tap(tester, _button('Cocokkan saldo'));
      await tester.enterText(_field('Saldo asli'), '1480000');
      await _tap(tester, _button('Lihat selisih'));
      expect(find.text('Rp20.000'), findsOneWidget);

      await _tap(tester, _button('Catat rinciannya'));
      expect(find.text('20.000'), findsOneWidget);
      await tester.enterText(_field('Nominal'), '15000');
      await _tap(tester, find.text('Makan & Minum'));
      await _tap(tester, _button('Simpan'));
      expect(find.text('Rp5.000'), findsOneWidget);

      // Changed on another device in between.
      await _tap(tester, _button('Simpan selisihnya'));
      expect(find.textContaining('baru saja berubah'), findsOneWidget);
      await _tap(tester, _button('Lihat selisih'));
      await _tap(tester, _button('Simpan selisihnya'));
      expect(find.textContaining('sudah sama dengan aslinya'), findsOneWidget);
      expect(_body(api, 'reconcile'), {
        'actual_balance': 1480000,
        'recorded_balance': 1486000,
      });
    });

    testWidgets('and never saves while a detail is on its way', (tester) async {
      final api = _api({
        'reconcile': [answer(200, 1500000, 1480000)],
        'transactions': [offline],
      });
      await _open(tester, api, path: '/dompet/a');
      await _tap(tester, _button('Cocokkan saldo'));
      await tester.enterText(_field('Saldo asli'), '1480000');
      await _tap(tester, _button('Lihat selisih'));
      await _tap(tester, _button('Catat rinciannya'));
      await tester.enterText(_field('Nominal'), '15000');
      await _tap(tester, find.text('Makan & Minum'));
      await _tap(tester, _button('Simpan'));
      expect(_button('Simpan selisihnya'), findsNothing);
      expect(_button('Lihat selisih'), findsOneWidget);
      expect(api.to('reconcile'), hasLength(1));
    });

    testWidgets('and sends what waits before saving', (tester) async {
      final api = _api({
        'reconcile': [answer(200, 1500000, 1480000)],
        'PATCH a': [offline],
      });
      await _open(tester, api, path: '/dompet/a');
      await _tap(tester, _button('Cocokkan saldo'));
      await tester.enterText(_field('Saldo asli'), '1480000');
      await _tap(tester, _button('Lihat selisih'));
      // Something is recorded elsewhere in the app, and the line drops.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      await container.read(rowActionsProvider).changeLatest(
        RowType.account,
        'a',
        {'name': 'BRI baru'},
      );
      await tester.pumpAndSettle();
      await _tap(tester, _button('Simpan selisihnya'));
      expect(api.to('reconcile'), hasLength(1));
      expect(find.textContaining('Tidak bisa tersambung'), findsOneWidget);
    });

    testWidgets('of a debt, typed as what is left', (tester) async {
      final api = _api({
        'reconcile': [
          answer(200, -250000, -250000),
          answer(201, -250000, -250000),
        ],
      });
      await _open(tester, api, path: '/dompet/k');
      await _tap(tester, _button('Cocokkan saldo'));
      await tester.enterText(_field('Sisa utang sebenarnya'), '250000');
      await _tap(tester, _button('Lihat selisih'));
      expect(find.text('Sudah cocok. Tidak ada selisih.'), findsOneWidget);
      expect(_body(api, 'reconcile')['actual_balance'], -250000);
    });

    testWidgets('only when the server knows everything', (tester) async {
      final api = _api({
        'PATCH a': [offline],
      });
      await _open(tester, api, path: '/dompet/a');
      await _tap(tester, _button('Arsipkan'));
      await _tap(tester, _button('Cocokkan saldo'));
      await tester.enterText(_field('Saldo asli'), '1');
      await _tap(tester, _button('Lihat selisih'));
      expect(api.to('reconcile'), isEmpty);
      expect(find.textContaining('Tidak bisa tersambung'), findsOneWidget);
      expect(_button('Lihat selisih'), findsOneWidget);
    });
  });

  test('writes days and moments', () {
    final today = DateTime(2026, 12, 24, 9);
    expect(
      apiMoment(DateTime.utc(2026, 12, 20, 2, 15, 0, 400)),
      '2026-12-20T02:15:00Z',
    );
    expect(formatDay(DateTime(2026, 12, 23, 23), today: today), 'Kemarin');
  });
}
