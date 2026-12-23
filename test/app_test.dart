import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

final _notReady = failure(503, 'not_ready', 'Database belum siap.');

FakeApi _api(List<Reply> health) => FakeApi({
  'refresh': [session(1)],
  'ready': health,
});

Widget _app(FakeApi api) => artaWith(api, MemoryTokenStore('refresh-0'));

void _setWidth(WidgetTester tester, double width) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('shows loading, then connected', (tester) async {
    final api = _api([ready]);
    await tester.pumpWidget(_app(api));
    expect(find.bySemanticsLabel('Memuat ARTA'), findsOneWidget);
    await tester.pump();
    await tester.pump();
    expect(find.text('Memeriksa server ARTA…'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Server ARTA tersambung.'), findsOneWidget);
    expect(
      api.to('ready').single.uri.toString(),
      'http://api.test/health/ready',
    );
  });

  testWidgets('shows the API message and can retry', (tester) async {
    await tester.pumpWidget(_app(_api([_notReady, ready])));
    await tester.pumpAndSettle();
    expect(find.text('Database belum siap.'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Server ARTA tersambung.'), findsOneWidget);
  });

  testWidgets('opens the glass sheet with the font credit', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(_app(_api([ready])));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tentang & kredit'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Figtree'), findsOneWidget);
    expect(find.text('Lihat semua lisensi'), findsOneWidget);
  });

  testWidgets('has a sidebar only on wide screens', (tester) async {
    for (final (width, sidebar) in [
      (390.0, false),
      (700.0, false),
      (1200.0, true),
    ]) {
      _setWidth(tester, width);
      await tester.pumpWidget(_app(_api([ready])));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(ListTile, 'Beranda'),
        sidebar ? findsOneWidget : findsNothing,
        reason: 'width $width',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('meets tap target and label guidelines, also at 200% text', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    _setWidth(tester, 360);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(_app(_api([_notReady])));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
