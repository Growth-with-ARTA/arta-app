import 'package:arta/app/router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

final _suggested = compoundingReply(
  initial: 10000000,
  monthly: 1000000,
  rows: [(1, 22000000, 790473, 22790473), (2, 34000000, 2235000, 36235000)],
);

final _inflated = compoundingReply(
  initial: 10000000,
  returnPercent: 5.5,
  inflationPercent: 3,
  rows: [(1, 10000000, 564079, 10256387)],
);

FakeApi _api(List<Reply> replies) => FakeApi({
  'refresh': [session(1)],
  'sync': [
    page(accounts: [walletJson('a', 'BCA')]),
  ],
  'compounding': replies,
});

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/wawasan/simulator',
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 4200);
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

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets('opens from Wawasan with what the server suggests', (
    tester,
  ) async {
    final api = _api([_suggested]);
    await _open(tester, api, path: '/wawasan');
    await tester.tap(find.text('Simulator compounding'));
    await tester.pumpAndSettle();

    expect(api.to('compounding').single.data, isEmpty);
    for (final line in [
      'Simulasi, bukan jaminan',
      'Simulasi, bukan jaminan. Hasil nyata bisa berbeda.',
      'Simulasi setelah 2 tahun',
      'Total setoran',
      'Hasil pengembangan',
      'Rp2.235.000',
      'Inflasi belum diperhitungkan.',
      'Dihitung dengan setoran awal Rp10.000.000, lalu Rp1.000.000 per bulan, imbal '
          'hasil 5% per tahun, inflasi 0% per tahun.',
      'Setoran Rp22.000.000 · hasil Rp790.473',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(find.text('Rp36.235.000'), findsNWidgets(2));
    // The note starts where the title does, not under the back button.
    expect(
      tester.getTopLeft(find.byIcon(Icons.info_outline_rounded).first).dx,
      tester.getTopLeft(find.text('Simulator')).dx,
    );
    expect(find.byType(BarChart), findsOneWidget);
  });

  testWidgets('sends every number, an empty amount as 0', (tester) async {
    final api = _api([_suggested, _inflated]);
    await _open(tester, api);
    await tester.enterText(_field('Setoran per bulan'), '');
    await tester.enterText(_field('Imbal hasil'), '5,5');
    await tester.enterText(_field('Durasi'), '1');
    await tester.enterText(_field('Inflasi, opsional'), '3');
    await tester.tap(find.text('Hitung'));
    await tester.pumpAndSettle();

    expect(api.to('compounding').last.data, {
      'initial': 10000000,
      'monthly': 0,
      'return_percent': 5.5,
      'years': 1,
      'inflation_percent': 3,
    });
    expect(
      find.text('Setara Rp10.256.387 dengan harga hari ini.'),
      findsOneWidget,
    );
    expect(find.textContaining('imbal hasil 5,5% per tahun'), findsOneWidget);
  });

  testWidgets('says what is wrong and keeps the last result', (tester) async {
    final api = _api([
      _suggested,
      (
        422,
        {
          'error': {
            'code': 'validation_failed',
            'message': 'Periksa lagi isian Anda.',
            'fields': {'years': 'Durasi 1 sampai 40 tahun.'},
          },
        },
      ),
      offline,
      _inflated,
    ]);
    await _open(tester, api);

    // No number at all does not reach the server.
    await tester.enterText(_field('Imbal hasil'), '5,,');
    await tester.tap(find.text('Hitung'));
    await tester.pumpAndSettle();
    expect(find.text('Tulis angka, misalnya 5,5.'), findsOneWidget);
    expect(api.to('compounding'), hasLength(1));

    await tester.enterText(_field('Imbal hasil'), '5');
    await tester.enterText(_field('Durasi'), '41');
    await tester.tap(find.text('Hitung'));
    await tester.pumpAndSettle();
    expect(find.text('Durasi 1 sampai 40 tahun.'), findsOneWidget);
    expect(find.text('Simulasi setelah 2 tahun'), findsOneWidget);

    await tester.tap(find.text('Hitung'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tidak bisa tersambung'), findsOneWidget);
    expect(find.text('Durasi 1 sampai 40 tahun.'), findsNothing);

    await tester.tap(find.text('Hitung'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tidak bisa tersambung'), findsNothing);
    expect(find.text('Simulasi setelah 1 tahun'), findsOneWidget);
  });

  testWidgets('asks for a deposit when there is none', (tester) async {
    await _open(tester, _api([compoundingReply()]));
    expect(find.textContaining('Isi setoran awal'), findsOneWidget);
    expect(find.textContaining('hanya asumsi'), findsOneWidget);
    expect(find.byType(BarChart), findsNothing);
  });

  testWidgets('can try again when the first answer fails', (tester) async {
    await _open(tester, _api([offline, _suggested]));
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Simulasi setelah 2 tahun'), findsOneWidget);
  });

  testWidgets('fits 40 years of large amounts and large text', (tester) async {
    await _open(
      tester,
      _api([
        compoundingReply(
          initial: 999999999999,
          inflationPercent: 3,
          rows: [
            for (var year = 1; year <= 40; year++)
              (year, 1000000000000 * year, 20000000000000, 9000000000000),
          ],
        ),
      ]),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Simulasi setelah 40 tahun'), findsOneWidget);
  });
}
