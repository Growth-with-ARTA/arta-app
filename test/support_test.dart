import 'package:arta/features/profile/ui/support_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// The page of the phone, without a phone.
class _Pages extends WebViewPlatform {
  final opened = <Uri>[];
  late _Delegate delegate;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => _Controller(params, this);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => delegate = _Delegate(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _Page(params);
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params, this.pages) : super.implementation();

  final _Pages pages;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}

  @override
  Future<void> loadRequest(LoadRequestParams params) async =>
      pages.opened.add(params.uri);
}

class _Delegate extends PlatformNavigationDelegate {
  _Delegate(super.params) : super.implementation();

  late NavigationRequestCallback follow;
  late PageEventCallback started, finished;
  late WebResourceErrorCallback failed;

  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback f) async =>
      follow = f;

  @override
  Future<void> setOnPageStarted(PageEventCallback f) async => started = f;

  @override
  Future<void> setOnPageFinished(PageEventCallback f) async => finished = f;

  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback f) async =>
      failed = f;
}

class _Page extends PlatformWebViewWidget {
  _Page(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const Text('halaman');
}

void main() {
  testWidgets('shows Saweria inside ARTA, and whose page it is', (
    tester,
  ) async {
    final pages = _Pages();
    WebViewPlatform.instance = pages;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openSupport(context),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(pages.opened, [Uri.parse('https://saweria.co/seihitsuyu')]);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    pages.delegate.finished('https://saweria.co/seihitsuyu');
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsNothing);

    // Another site shows its own name.
    pages.delegate.started('https://bayar.example.com/qris');
    pages.delegate.finished('https://bayar.example.com/qris');
    await tester.pumpAndSettle();
    expect(find.text('bayar.example.com'), findsOneWidget);
    expect(
      await pages.delegate.follow(
        const NavigationRequest(url: 'https://saweria.co/a', isMainFrame: true),
      ),
      NavigationDecision.navigate,
    );
    // A payment app that is not on this phone. The answer comes from outside
    // the clock of the test.
    expect(
      await tester.runAsync(
        () async => pages.delegate.follow(
          const NavigationRequest(url: 'gojek://bayar', isMainFrame: true),
        ),
      ),
      NavigationDecision.prevent,
    );
    await tester.pump();
    expect(find.textContaining('Coba bayar dengan QRIS'), findsOneWidget);

    pages.delegate.failed(
      const WebResourceError(
        errorCode: -2,
        description: '',
        isForMainFrame: true,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    expect(pages.opened, hasLength(2));
    expect(find.text('halaman'), findsOneWidget);

    pages.delegate.finished('https://saweria.co/seihitsuyu');
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('halaman'), findsNothing);
  });
}
