import 'package:arta/app/router.dart';
import 'package:arta/core/format.dart';
import 'package:arta/features/market/ui/price_screen.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fakes.dart';

Reply history(
  String range, {
  List<int> prices = const [2000000, 1900000, 2100000],
  int change = 100000,
  num percent = 5,
}) => (
  200,
  {
    'asset': 'gold',
    'range': range,
    'points': [
      for (final (index, price) in prices.indexed)
        {'at': '2026-12-${20 + index}T10:00:00Z', 'price': price},
    ],
    'change': change,
    'change_percent': percent,
    'low': prices.reduce((a, b) => a < b ? a : b),
    'high': prices.reduce((a, b) => a > b ? a : b),
  },
);

FakeApi _api(Map<String, List<Reply>> more) => FakeApi({
  'refresh': [session(1)],
  'sync': [
    page(accounts: [walletJson('a', 'BCA')]),
  ],
  'overview': [
    overviewReply(
      market: {
        'date': '2026-12-24',
        'usd': 18433,
        'gold_gram': 2161856,
        'btc': 873595869,
      },
    ),
  ],
  ...more,
});

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/harga/emas',
  double textScale = 1,
  double width = 360,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 2400);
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
  testWidgets('a price of Beranda opens its chart', (tester) async {
    final api = _api({
      'history?asset=gold&range=1m': [history('1m')],
    });
    await _open(tester, api, path: '/');
    await tester.tap(find.text('1 gram emas'));
    await tester.pumpAndSettle();

    expect(find.byType(PriceScreen), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
    for (final line in [
      'Emas',
      'Rp2.100.000',
      'Naik Rp100.000 atau 5% dalam 31 hari',
      'Rp1.900.000',
    ]) {
      expect(find.text(line), findsWidgets, reason: line);
    }
    expect(find.textContaining('kontrak berjangka'), findsOneWidget);
  });

  testWidgets('each range asks the server, and the last chart stays while it '
      'loads', (tester) async {
    final api = _api({
      'history?asset=gold&range=1m': [history('1m')],
      'history?asset=gold&range=1d': [
        history('1d', change: -5000, percent: -0.25),
      ],
      'history?asset=gold&range=5y': [history('5y', change: 0, percent: 0)],
      'history?asset=gold&range=1w': [history('1w')],
      'history?asset=gold&range=1y': [history('1y')],
    });
    await _open(tester, api);

    await tester.tap(find.text('Hari'));
    await tester.pump();
    // Still the month, with its own words.
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.textContaining('dalam 31 hari'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Turun Rp5.000 atau 0,25% dalam 24 jam'), findsOneWidget);

    await tester.tap(find.text('5 tahun'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak berubah dalam 5 tahun'), findsOneWidget);
    for (final range in ['Minggu', '1 tahun']) {
      await tester.tap(find.text(range));
      await tester.pumpAndSettle();
    }
    expect(
      [for (final r in api.to('history')) r.uri.queryParameters['range']],
      ['1m', '1d', '5y', '1w', '1y'],
    );
  });

  testWidgets('a failure says why and can be tried again', (tester) async {
    final api = _api({
      'history?asset=gold&range=1m': [
        failure(503, 'market_unavailable', 'Grafik harga belum bisa diambil.'),
        history('1m'),
      ],
      'history?asset=gold&range=1d': [offline, history('1d')],
    });
    await _open(tester, api);
    expect(find.text('Grafik harga belum bisa diambil.'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.byType(LineChart), findsOneWidget);

    // Another range that fails leaves the month on screen.
    await tester.tap(find.text('Hari'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tidak bisa tersambung'), findsOneWidget);
    expect(find.textContaining('dalam 31 hari'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('dalam 24 jam'), findsOneWidget);
  });

  testWidgets('fits a narrow phone with large text, and a flat price', (
    tester,
  ) async {
    for (final scale in [1.0, 1.2, 2.0]) {
      await _open(
        tester,
        _api({
          'history': [
            history('1m', prices: [18425, 18425], change: 0, percent: 0),
          ],
        }),
        path: '/harga/dolar',
        textScale: scale,
      );
      expect(find.byType(LineChart), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'scale $scale');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('an unknown price is Beranda', (tester) async {
    await _open(tester, _api({}), path: '/harga/perak');
    expect(find.byType(PriceScreen), findsNothing);
    expect(find.text('Harga pasar'), findsOneWidget);
  });

  test('an axis keeps the lines apart', () async {
    await initializeDateFormatting('id_ID');
    expect(
      [
        formatAxis(18300, 100),
        formatAxis(2140000, 20000),
        formatAxis(880000000, 20000000),
        formatAxis(1500000000, 500000000),
        formatAxis(900, 50),
      ],
      ['18,3 rb', '2,14 jt', '880 jt', '1,5 M', '900'],
    );
  });
}
