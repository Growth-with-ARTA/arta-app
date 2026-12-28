import 'dart:async';

import 'package:arta/app/router.dart';
import 'package:arta/shared/page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

FakeApi _api(Map<String, List<Reply>> replies) => FakeApi({
  'refresh': [session(1)],
  'sync': [
    page(accounts: [walletJson('a', 'BCA')]),
  ],
  ...replies,
});

FakeApi _adminApi([Map<String, List<Reply>> replies = const {}]) => _api({
  'sync': [
    page(admin: true, accounts: [walletJson('a', 'BCA')]),
  ],
  'registrations?status=pending': [
    people([person('Ada', 'pending'), person('Bima', 'pending')]),
  ],
  'registrations?status=active': [
    people([person('Citra', 'active')]),
  ],
  'registrations?status=rejected': [people([])],
  ...replies,
});

Future<void> _open(WidgetTester tester, FakeApi api, [String? path]) async {
  await tester.pumpWidget(artaWith(api, MemoryTokenStore('refresh-0')));
  await tester.pumpAndSettle();
  if (path == null) return;
  ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider)
      .go(path);
  await tester.pumpAndSettle();
}

void _setWidth(WidgetTester tester, double width) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
  addTearDown(tester.view.reset);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  // In the middle, away from the pill at the bottom.
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

const _approvals = '/akun/pengguna-baru';

void main() {
  testWidgets('shows loading, then the account', (tester) async {
    final api = _api({});
    await tester.pumpWidget(artaWith(api, MemoryTokenStore('refresh-0')));
    expect(find.bySemanticsLabel('Memuat ARTA'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Halo, Budi'), findsOneWidget);
    expect(find.bySemanticsLabel('Memuat ARTA'), findsNothing);
    expect(find.textContaining('Tersinkron'), findsOneWidget);
    expect(api.to('sync').single.headers['Authorization'], 'Bearer access-1');
    expect(api.to('registrations'), isEmpty);
  });

  testWidgets('the opening forms the mark before any page', (tester) async {
    await tester.pumpWidget(artaWith(_api({}), MemoryTokenStore('refresh-0')));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.bySemanticsLabel('Memuat ARTA'), findsOneWidget);
    expect(find.byType(Scaffold), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.bySemanticsLabel('Memuat ARTA'), findsNothing);
  });

  testWidgets('a tap skips the opening', (tester) async {
    await tester.pumpWidget(artaWith(_api({}), MemoryTokenStore('refresh-0')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.bySemanticsLabel('Memuat ARTA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.bySemanticsLabel('Memuat ARTA'), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion skips the opening', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(artaWith(_api({}), MemoryTokenStore('refresh-0')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 1));
    }
    expect(find.text('Halo, Budi'), findsOneWidget);
    expect(find.bySemanticsLabel('Memuat ARTA'), findsNothing);
  });

  testWidgets('shows the API message and can retry', (tester) async {
    final failed = failure(500, 'internal_error', 'Server sedang bermasalah.');
    await _open(
      tester,
      _api({
        'sync': [
          failed,
          page(accounts: [walletJson('a', 'BCA')]),
        ],
      }),
    );
    expect(find.text('Server sedang bermasalah.'), findsOneWidget);
    expect(find.textContaining('Tersinkron'), findsNothing);

    await _tap(tester, find.text('Coba lagi'));
    expect(find.textContaining('Tersinkron'), findsOneWidget);
  });

  testWidgets('only the admin sees the approvals', (tester) async {
    await _open(tester, _api({}), '/akun');
    expect(find.text('budi@example.com'), findsOneWidget);
    expect(find.text('Setujui pengguna baru'), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await _open(tester, _adminApi());
    // Beranda says nothing about approvals.
    expect(find.textContaining('pendaftar'), findsNothing);
    await _tap(tester, find.byTooltip('Akun'));
    expect(find.bySemanticsLabel(RegExp('2 menunggu')), findsOneWidget);
    await _tap(tester, find.text('Setujui pengguna baru'));
    expect(find.text('Pengguna baru'), findsOneWidget);
  });

  testWidgets('approves someone in the queue', (tester) async {
    final api = _adminApi({
      'approve': [
        failure(500, 'internal_error', 'Coba lagi nanti.'),
        (200, person('Ada', 'active')),
      ],
    });
    await _open(tester, api, _approvals);
    await _tap(tester, find.text('Ada'));
    await _tap(tester, find.text('Setujui'));
    expect(find.text('Coba lagi nanti.'), findsOneWidget);

    await _tap(tester, find.text('Setujui'));
    expect(api.to('approve').last.uri.path, endsWith('/Ada/approve'));
    expect(find.textContaining('Ada bisa masuk'), findsOneWidget);
    expect(find.text('Bima'), findsOneWidget);
    expect(find.text('Ada'), findsNothing);
    expect(find.bySemanticsLabel('Menunggu, 1 akun'), findsOneWidget);

    await _tap(tester, find.text('Disetujui'));
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Citra'), findsOneWidget);
  });

  testWidgets('asks once more before taking access away', (tester) async {
    final api = _adminApi({
      'reject': [(200, person('Citra', 'rejected'))],
    });
    await _open(tester, api, _approvals);
    await _tap(tester, find.text('Disetujui'));
    await _tap(tester, find.text('Citra'));
    await _tap(tester, find.text('Cabut akses'));
    expect(find.text('Cabut akses Citra?'), findsOneWidget);
    expect(api.to('reject'), isEmpty);

    await _tap(tester, find.text('Batal'));
    await _tap(tester, find.text('Cabut akses'));
    await _tap(tester, find.text('Ya, cabut akses'));
    expect(api.to('reject'), hasLength(1));
    expect(find.text('Belum ada akun yang disetujui.'), findsOneWidget);
    await _tap(tester, find.text('Ditolak'));
    expect(find.text('Citra'), findsOneWidget);
  });

  testWidgets('the approvals show loading, empty and error', (tester) async {
    final api = _adminApi({
      'registrations?status=pending': [
        failure(404, 'not_found', 'Alamat tidak ditemukan.'),
        people([]),
      ],
    });
    await _open(tester, api, _approvals);
    expect(find.text('Alamat tidak ditemukan.'), findsOneWidget);
    final answer = Completer<void>();
    api.before = (_) => answer.future;
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('Memuat pendaftar'), findsOneWidget);
    answer.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('Tidak ada yang menunggu'), findsOneWidget);
  });

  testWidgets('losing access signs out at the next request', (tester) async {
    final gone = failure(401, 'invalid_session', 'Sesi Anda berakhir.');
    await _open(
      tester,
      _api({
        'refresh': [session(1), gone],
        'sync': [gone],
      }),
    );
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
    expect(find.text('Sesi Anda berakhir.'), findsOneWidget);
  });

  testWidgets('coming back to the app checks the access again', (tester) async {
    final gone = failure(401, 'invalid_session', 'Sesi Anda berakhir.');
    await _open(
      tester,
      _api({
        'refresh': [session(1), gone],
        'sync': [
          page(accounts: [walletJson('a', 'BCA')]),
          gone,
        ],
      }),
    );
    expect(find.text('Halo, Budi'), findsOneWidget);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('Sesi Anda berakhir.'), findsOneWidget);
  });

  testWidgets('opens the sheet with the credits', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _open(tester, _api({}), '/akun');
    await _tap(tester, find.text('Tentang dan kredit'));
    expect(find.textContaining('Figtree'), findsOneWidget);
    expect(find.textContaining('tidak berafiliasi'), findsOneWidget);
    expect(find.textContaining('bukan nasihat keuangan'), findsOneWidget);
    expect(find.text('Lihat semua lisensi'), findsOneWidget);
  });

  testWidgets('has every menu within reach, by name', (tester) async {
    const menus = {
      'Transaksi': '/transaksi',
      'Dompet': '/dompet',
      'Rencana': '/rencana',
      'Wawasan': '/wawasan',
      'Tanya ARTA': '/tanya',
      'Beranda': '/',
    };
    for (final width in [360.0, 1200.0]) {
      _setWidth(tester, width);
      await _open(tester, _api({}));
      final router = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      ).read(routerProvider);
      for (final MapEntry(key: label, value: path) in menus.entries) {
        await tester.tap(find.bySemanticsLabel(label));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, path);
        expect(tester.takeException(), isNull, reason: '$path at $width');
      }
      // The names are only read out; on a phone nothing is written.
      expect(
        find.text('Wawasan'),
        width == 360 ? findsNothing : findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('folds the sidebar, and remembers it', (tester) async {
    _setWidth(tester, 1200);
    final device = MemoryDevice();
    Future<void> open() async {
      await tester.pumpWidget(
        artaWith(_api({}), MemoryTokenStore('refresh-0', '1'), device),
      );
      await tester.pumpAndSettle();
    }

    double left() => tester.getTopLeft(find.byType(ListView).last).dx;
    await open();
    final wide = left();
    await tester.tap(find.bySemanticsLabel('Tutup sidebar'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle(); // the choice is stored first
    expect(tester.takeException(), isNull);
    expect(left(), lessThan(wide));
    expect(find.byTooltip('Transaksi'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Transaksi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada transaksi.'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await open();
    await tester.tap(find.bySemanticsLabel('Buka sidebar'));
    await tester.pumpAndSettle();
    expect(left(), wide);
  });

  testWidgets('every page uses the full width of a wide screen', (
    tester,
  ) async {
    for (final width in [1280.0, 1917.0]) {
      _setWidth(tester, width);
      for (final path in [
        '/',
        '/akun',
        '/akun/kategori',
        '/akun/perangkat',
        '/akun/ai',
        '/rencana',
        '/wawasan',
        '/wawasan/simulator',
        '/wawasan/insight',
        '/tanya',
        '/privasi',
      ]) {
        await _open(tester, _api({}), path);
        expect(tester.takeException(), isNull, reason: '$path at $width');
        final right = tester
            .widgetList(find.byType(ListView))
            .map((list) => tester.getRect(find.byWidget(list)).right)
            .reduce((a, b) => a > b ? a : b);
        expect(right, greaterThan(width - 40), reason: '$path at $width');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('cards stand beside each other as far as there is room', (
    tester,
  ) async {
    for (final (width, lefts) in [
      (360.0, {0.0}),
      (1000.0, {0.0, 506.0}),
      (1900.0, {0.0, 637.3, 1274.7}),
    ]) {
      _setWidth(tester, width);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SingleChildScrollView(
            child: PanelColumns(
              children: [
                for (var i = 0; i < 4; i++)
                  SizedBox(key: ValueKey(i), height: 50),
              ],
            ),
          ),
        ),
      );
      expect({
        for (var i = 0; i < 4; i++)
          (tester.getTopLeft(find.byKey(ValueKey(i))).dx * 10).round() / 10,
      }, lefts);
    }
  });

  testWidgets('the home card shows money and debt in one line when wide', (
    tester,
  ) async {
    for (final width in [1000.0, 1917.0]) {
      _setWidth(tester, width);
      await _open(
        tester,
        _api({
          'sync': [
            page(accounts: [walletJson('a', 'BRI', balance: 999999999999)]),
          ],
          'overview': [overviewReply(money: 999999999999, debt: 888888888888)],
        }),
        '/',
      );
      expect(tester.takeException(), isNull, reason: '$width');
      final total = tester.getRect(find.text('Total uang'));
      final debt = tester.getRect(find.text('Total utang'));
      expect(debt.left, greaterThan(total.right));
      expect((debt.top - total.top).abs(), lessThan(40));
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('Profil dan periode has no brackets', (tester) async {
    _setWidth(tester, 1200);
    await _open(tester, _api({}), '/akun');
    await _tap(tester, find.text('Profil dan periode'));
    expect(find.text('Simpan'), findsOneWidget);
    expect(find.textContaining('('), findsNothing);
  });

  testWidgets('has a sidebar only on wide screens', (tester) async {
    for (final (width, sidebar) in [
      (390.0, false),
      (700.0, false),
      (1200.0, true),
    ]) {
      _setWidth(tester, width);
      await _open(tester, _api({}));
      expect(
        find.bySemanticsLabel('Tutup sidebar'),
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

    Future<void> check(String what) async {
      expect(tester.takeException(), isNull, reason: what);
      // Seven days across 360 px cannot be 48 each; 44 is the least of iOS.
      await expectLater(
        tester,
        meetsGuideline(
          what == '/rencana'
              ? iOSTapTargetGuideline
              : androidTapTargetGuideline,
        ),
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }

    for (final path in [
      '/',
      '/akun',
      '/rencana',
      '/wawasan',
      '/tanya',
      _approvals,
    ]) {
      await _open(tester, _adminApi(), path);
      await check(path);
      if (path == _approvals) {
        await tester.scrollUntilVisible(find.text('Ada'), 200);
        await check('$path, scrolled');
        await _tap(tester, find.text('Ada'));
        await check('sheet');
      }
      await tester.pumpWidget(const SizedBox());
    }
    await _open(
      tester,
      _api({
        'sync': [offline],
      }),
    );
    await check('offline');
    handle.dispose();
  });
}
