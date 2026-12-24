import 'package:arta/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'fakes.dart';

/// On the second step: a debt, a goal, and one more goal from the wants.
final _second = allocationReply(
  step: 2,
  income: (9100000, 'average', 8500000, 9100000),
  needs: (4346000, 48, 'average', 4346000, 2550000),
  wants: (2730000, 30, 'share'),
  savings: (2024000, 22),
  recorded: (4396000, 710000, -50000),
  rows: [
    ('savings', 'debt', 'installment', 'm', 300000, 300000),
    ('savings', 'debt', 'smallest_debt', 'm', 500000, 500000),
    ('savings', 'goal', 'goal_target', 'l', 1224000, 7400000),
    ('wants', 'goal', 'goal_estimate', 'h', 571429, 571429),
    ('wants', 'free', 'remainder', null, 2158571, 2158571),
  ],
);

FakeApi _api(Reply allocation) => FakeApi({
  'refresh': [session(1)],
  'sync': [
    page(
      accounts: [walletJson('a', 'BCA'), debtJson('m', 'Cicilan Motor')],
      goals: [goalJson('l', 'Laptop'), goalJson('h', 'Liburan', priority: 3)],
    ),
  ],
  'allocation': [allocation],
});

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/wawasan/rencana-alokasi',
  MemoryDevice? device,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 4200);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    artaWith(api, MemoryTokenStore('refresh-0', '1'), device),
  );
  await tester.pumpAndSettle();
  _router(tester).go(path);
  await tester.pumpAndSettle();
}

GoRouter _router(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider);

void main() {
  testWidgets('opens from Wawasan and says why for each amount', (
    tester,
  ) async {
    await _open(tester, _api(_second), path: '/wawasan');
    await tester.tap(find.text('Saran tabungan Rp2.024.000 per periode'));
    await tester.pumpAndSettle();

    for (final line in [
      'Rp9.100.000',
      'Rp4.346.000 · 48%',
      'Rp2.730.000 · 30%',
      'Rp2.024.000 · 22%',
      'Rata-rata 3 periode terakhir, karena lebih besar dari yang tercatat '
          'sejauh ini (Rp8.500.000).',
      'Rata-rata 3 periode terakhir.',
      'Paling banyak 30% dari pemasukan.',
      'Yang tersisa setelah kebutuhan dan keinginan.',
      'Tercatat sejauh ini Rp710.000.',
      'Tercatat sejauh ini −Rp50.000.',
      'Cicilan rutin per periode.',
      'Dilunasi mulai dari sisa terkecil. Butuh Rp500.000 di luar cicilan '
          'rutin.',
      'Kurang Rp7.400.000 dari targetnya.',
      'Estimasi Rp571.429 per periode sampai tenggatnya.',
      'Sisa bagian keinginan, bebas Anda pakai.',
      'Laptop',
      'Liburan',
      'Rp1.224.000',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(find.text('Cicilan Motor'), findsNWidgets(2));
    expect(find.textContaining('Data belum lengkap'), findsNothing);
    expect(find.textContaining('bukan nasihat keuangan'), findsOneWidget);

    await tester.tap(find.text('Tangga 2 menentukan urutannya'));
    await tester.pumpAndSettle();
    expect(_router(tester).state.uri.path, '/wawasan/7-tangga');
  });

  testWidgets('names the order of the later steps', (tester) async {
    await _open(
      tester,
      _api(
        allocationReply(
          periods: 1,
          step: 4,
          income: (10000000, 'recorded', 10000000, 9000000),
          needs: (6000000, 60, 'recurring', 5000000, 6000000),
          wants: (2000000, 20, 'savings'),
          savings: (2000000, 20),
          rows: [
            ('savings', 'investment', 'invest_fifth', null, 2000000, 2000000),
            ('savings', 'investment', 'remainder', null, 1, 1),
            ('wants', 'free', 'remainder', null, 2000000, 2000000),
          ],
        ),
      ),
    );
    for (final line in [
      'Yang sudah tercatat di periode ini. Rata-rata periode lalu Rp9.000.000.',
      'Dari transaksi berulang, karena lebih besar dari rata-rata periode '
          'lalu (Rp5.000.000).',
      'Yang tersisa setelah kebutuhan dan 20% untuk tabungan.',
      '20% dari pemasukan, yaitu Rp2.000.000.',
      'Investasi tambahan',
      'Data belum lengkap: baru 1 dari 3 periode.',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    // The part itself says it already when no goal takes from it.
    expect(find.text('Pembagian keinginan'), findsNothing);
  });

  testWidgets('says what is short without judging', (tester) async {
    await _open(
      tester,
      _api(
        allocationReply(
          income: (1000000, 'average', 0, 1000000),
          needs: (1200000, 120, 'average', 1200000, 0),
          wants: (0, 0, 'savings'),
          needsShort: 200000,
          installmentsShort: 50000,
          rows: [('savings', 'debt', 'installment', 'm', 0, 50000)],
        ),
      ),
    );
    expect(
      find.textContaining('Kebutuhan melebihi pendapatan Rp200.000'),
      findsOneWidget,
    );
    expect(find.text('Cicilan belum tertutup Rp50.000.'), findsOneWidget);
    expect(
      find.text('Cicilan rutin Rp50.000, belum tertutup seluruhnya.'),
      findsOneWidget,
    );
    expect(find.textContaining('agal'), findsNothing);
  });

  for (final (periods, says) in [
    (0, 'satu periode yang sudah berakhir'),
    (2, 'belum ada pemasukan yang tercatat'),
  ]) {
    testWidgets('has no plan yet: $says', (tester) async {
      await _open(tester, _api(allocationReply(periods: periods)));
      expect(find.textContaining(says), findsOneWidget);
      await tester.tap(find.text('Catat transaksi'));
      await tester.pumpAndSettle();
      expect(find.text('Nominal'), findsWidgets);
    });
  }

  testWidgets('keeps the last answer without a connection', (tester) async {
    final device = MemoryDevice();
    await _open(tester, _api(_second), device: device);
    await tester.pumpWidget(const SizedBox());
    await _open(
      tester,
      FakeApi({
        'refresh': [offline],
      }),
      device: device,
    );
    expect(find.text('Rp2.024.000 · 22%'), findsOneWidget);
  });

  testWidgets('a server without it does not break the sync', (tester) async {
    await _open(
      tester,
      _api(failure(404, 'not_found', 'Alamat tidak ditemukan.')),
    );
    expect(find.textContaining('belum tersedia dari server'), findsOneWidget);
    expect(find.textContaining('Tersinkron'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    final handle = tester.ensureSemantics();
    for (final path in ['/wawasan', '/wawasan/rencana-alokasi']) {
      await _open(tester, _api(_second), path: path, textScale: 2);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.pumpWidget(const SizedBox());
    }
    handle.dispose();
  });
}
