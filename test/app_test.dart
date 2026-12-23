import 'dart:typed_data';

import 'package:arta/core/api/api_client.dart';
import 'package:arta/main.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers each request with the next status in [statuses].
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.statuses);

  final List<int> statuses;
  final requested = <Uri>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requested.add(options.uri);
    final status = statuses.removeAt(0);
    return ResponseBody.fromString(
      status == 200
          ? '{"status":"ok"}'
          : '{"error":{"code":"not_ready","message":"Database belum siap."}}',
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Widget _app(_FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))
    ..httpClientAdapter = adapter;
  return ArtaRoot(overrides: [dioProvider.overrideWithValue(dio)]);
}

void _setWidth(WidgetTester tester, double width) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('shows loading, then connected', (tester) async {
    final adapter = _FakeAdapter([200]);
    await tester.pumpWidget(_app(adapter));
    await tester.pump();
    expect(find.text('Memeriksa server ARTA…'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Server ARTA tersambung.'), findsOneWidget);
    expect(adapter.requested.single.toString(), 'http://api.test/health/ready');
  });

  testWidgets('shows the API message and can retry', (tester) async {
    await tester.pumpWidget(_app(_FakeAdapter([503, 200])));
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
    await tester.pumpWidget(_app(_FakeAdapter([200])));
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
      await tester.pumpWidget(_app(_FakeAdapter([200])));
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

    await tester.pumpWidget(_app(_FakeAdapter([503])));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
