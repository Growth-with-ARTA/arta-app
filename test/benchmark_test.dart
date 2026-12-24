import 'package:arta/app/router.dart';
import 'package:arta/shared/display.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

final _november = {
  'period': {'start': '2026-11-01', 'end': '2026-11-30'},
  'summary': {
    'income': 5000000,
    'needs': {'amount': 2050000, 'percent': 41},
    'wants': {'amount': 1500000, 'percent': 30},
    'savings': {'amount': 1000000, 'percent': 20},
    'unallocated': {'amount': 450000, 'percent': 9},
  },
};

final _known = benchmarkReply(
  income: 5000000,
  needs: (2502500, 50),
  wants: (1900000, 38),
  savings: (-250000, -5),
  unallocated: (847500, 17),
  pieces: [
    ('debt', null, 'needs', 1500000, 30, 1500000),
    ('category', 'hobi', 'wants', 1900000, 38, 1500000),
    ('category', 'makan', 'needs', 900000, 18, 550000),
    ('fee', null, 'needs', 102500, 2, 0),
  ],
  previous: _november,
);

FakeApi _api(Reply benchmark) => FakeApi({
  'refresh': [session(1)],
  'sync': [
    page(
      accounts: [walletJson('a', 'BCA')],
      categories: [
        categoryJson('makan', 'Makan & Minum'),
        categoryJson('hobi', 'Hobi', bucket: 'wants'),
      ],
    ),
  ],
  'benchmark': [benchmark],
});

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/wawasan/50-30-20',
  MemoryDevice? device,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 3200);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    artaWith(api, MemoryTokenStore('refresh-0', '1'), device),
  );
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider)
      .go(path);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens from Wawasan and shows the actual next to 50/30/20', (
    tester,
  ) async {
    await _open(tester, _api(_known), path: '/wawasan');
    await tester.tap(find.text('Kebutuhan 50%, keinginan 38%, tabungan −5%'));
    await tester.pumpAndSettle();

    expect(find.text('Rp2.502.500 · 50%'), findsOneWidget);
    expect(
      find.text('Sama dengan pembanding 50% (Rp2.500.000)'),
      findsOneWidget,
    );
    expect(find.text('Di atas pembanding 30% (Rp1.500.000)'), findsOneWidget);
    expect(find.text('Di bawah pembanding 20% (Rp1.000.000)'), findsOneWidget);
    expect(find.text('−Rp250.000 · −5%'), findsOneWidget);
    expect(find.textContaining('Simpanan terpakai'), findsOneWidget);
    expect(find.text('Periode lalu Rp2.050.000 · 41%'), findsOneWidget);
    expect(
      tester.widgetList<ShareBar>(find.byType(ShareBar)).map((b) => b.mark),
      [50, 30, 20, null],
    );

    for (final read in [
      'Keinginan, Rp1.900.000 · 38%, Di atas pembanding 30% (Rp1.500.000), '
          'Periode lalu Rp1.500.000 · 30%',
      'Makan & Minum, Rp900.000, 18% dari pemasukan, Periode lalu Rp550.000',
    ]) {
      expect(find.bySemanticsLabel(read), findsOneWidget);
    }

    expect(find.text('Rincian kebutuhan'), findsOneWidget);
    expect(find.text('Makan & Minum'), findsOneWidget);
    expect(find.text('Rp900.000'), findsOneWidget);
    expect(
      find.text('18% dari pemasukan\nPeriode lalu Rp550.000'),
      findsOneWidget,
    );
    expect(find.text('Pembayaran utang'), findsOneWidget);
    expect(find.text('Biaya admin dan bunga'), findsOneWidget);
    expect(find.textContaining('Tidak ada di periode lalu'), findsOneWidget);
    expect(find.text('Rincian keinginan'), findsOneWidget);
    expect(find.textContaining('bukan aturan'), findsOneWidget);
    expect(find.textContaining('agal'), findsNothing);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Wawasan'), findsOneWidget);
  });

  testWidgets('shows amounts without shares before any income', (tester) async {
    await _open(
      tester,
      _api(
        benchmarkReply(
          needs: (25000, null),
          unallocated: (-25000, null),
          pieces: [('category', 'makan', 'needs', 25000, null, null)],
        ),
      ),
    );
    expect(find.text('Belum ada'), findsOneWidget);
    expect(find.text('Rp25.000'), findsNWidgets(2));
    expect(find.textContaining('setelah ada pemasukan'), findsOneWidget);
    expect(find.byType(ShareBar), findsNothing);
    expect(find.textContaining('eriode lalu'), findsNothing);
  });

  testWidgets('says how to begin when there is nothing', (tester) async {
    await _open(tester, _api(benchmarkReply()));
    expect(find.textContaining('Belum ada catatan'), findsOneWidget);
    await tester.tap(find.text('Catat transaksi'));
    await tester.pumpAndSettle();
    expect(find.text('Nominal'), findsOneWidget);
  });

  testWidgets('keeps the last answer without a connection', (tester) async {
    final device = MemoryDevice();
    await _open(tester, _api(_known), device: device);
    await tester.pumpWidget(const SizedBox());
    await _open(
      tester,
      FakeApi({
        'refresh': [offline],
      }),
      device: device,
    );
    expect(find.text('Rp2.502.500 · 50%'), findsOneWidget);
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
    for (final path in ['/wawasan', '/wawasan/50-30-20']) {
      await _open(tester, _api(_known), path: path, textScale: 2);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.pumpWidget(const SizedBox());
    }
    handle.dispose();
  });
}
