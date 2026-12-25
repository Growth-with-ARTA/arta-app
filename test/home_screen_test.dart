import 'package:arta/core/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

FakeApi _api(List<Reply> overview, {List<Reply>? sync}) => FakeApi({
  'refresh': [session(1)],
  'sync':
      sync ??
      [
        page(
          accounts: [
            walletJson('a', 'BCA'),
            walletJson('b', 'GoPay', balance: 7000),
          ],
        ),
      ],
  'overview': overview,
});

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  MemoryDevice? device,
  double textScale = 1,
  double width = 375,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 1800);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    artaWith(api, MemoryTokenStore('refresh-0', '1'), device),
  );
  await tester.pumpAndSettle();
}

final _full = overviewReply(
  money: 5808500,
  debt: 370000,
  income: 5200000,
  needs: (893000, 17),
  wants: (216500, 4),
  savings: (-120000, -2),
  unallocated: (4210500, 81),
  out: 20000,
  toReconcile: ['b'],
);

void main() {
  // An overflow fails the test by itself.
  testWidgets('fits the smallest phone', (tester) async {
    await _open(tester, _api([_full]), width: 320);
    expect(find.text('GoPay'), findsWidgets);
    expect(find.textContaining('Rp7.000\n'), findsOneWidget);
  });

  testWidgets('says what there is and where it went', (tester) async {
    await _open(tester, _api([_full]));
    expect(find.text('Rp5.808.500'), findsOneWidget);
    expect(find.text('Rp370.000'), findsOneWidget);
    expect(find.text('Rp5.438.500'), findsOneWidget);
    expect(
      find.text(formatRange(DateTime(2026, 12), DateTime(2026, 12, 31))),
      findsOneWidget,
    );
    expect(find.text('Rp893.000 · 17%'), findsOneWidget);
    expect(find.text('−Rp120.000 · -2%'), findsNothing);
    expect(find.text('−Rp120.000 · −2%'), findsOneWidget);
    expect(
      find.text('Simpanan terpakai atau utang bertambah.'),
      findsOneWidget,
    );
    expect(find.text('Rp20.000'), findsOneWidget);
    expect(find.text('Masuk, belum tercatat'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(4));

    expect(find.text('Belum pernah dicocokkan'), findsOneWidget);
    await tester.tap(find.text('Belum pernah dicocokkan'));
    await tester.pumpAndSettle();
    expect(find.text('Cocokkan saldo'), findsOneWidget);
    expect(find.text('GoPay'), findsWidgets);
  });

  testWidgets('has no shares without income, and no bars', (tester) async {
    await _open(
      tester,
      _api([overviewReply(needs: (25000, null), unallocated: (-25000, null))]),
    );
    expect(find.text('Belum ada'), findsOneWidget);
    expect(find.text('−Rp25.000'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Total utang'), findsNothing);
    expect(find.text('Belum dicocokkan periode ini'), findsNothing);
  });

  testWidgets('explains an empty period', (tester) async {
    await _open(tester, _api([overviewReply()]));
    expect(
      find.textContaining('Belum ada catatan di periode ini'),
      findsOneWidget,
    );
    expect(find.text('Kebutuhan'), findsNothing);
  });

  testWidgets('offers to try again, with the wallets still there', (
    tester,
  ) async {
    await _open(
      tester,
      _api([failure(500, 'internal_error', 'Ada masalah di server.'), _full]),
    );
    expect(find.text('Ada masalah di server.'), findsWidgets);
    expect(find.text('BCA'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Rp5.808.500'), findsOneWidget);
  });

  testWidgets('keeps the last numbers without a connection', (tester) async {
    final device = MemoryDevice();
    await _open(tester, _api([_full]), device: device);
    await tester.pumpWidget(const SizedBox());
    await _open(tester, _api([offline], sync: [offline]), device: device);
    expect(find.text('Rp5.808.500'), findsOneWidget);
    expect(find.textContaining('Tanpa koneksi'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await _open(tester, _api([_full]), textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('Rp5.808.500'), findsOneWidget);
  });
}
