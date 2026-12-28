import 'dart:convert';

import 'package:arta/app/router.dart';
import 'package:arta/features/profile/data/profile_repository.dart';
import 'package:arta/features/profile/state/my_data_view_model.dart';
import 'package:arta/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _windows =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36';

Map<String, Object?> _device(
  String id,
  String userAgent, {
  bool current = false,
}) => {
  'id': id,
  'user_agent': userAgent,
  'last_active_at': '2026-12-20T05:00:00Z',
  'current': current,
};

final _wrong = failure(422, 'validation_failed', 'Periksa lagi isian Anda.', {
  'password': 'Password salah.',
});

FakeApi _api([Map<String, List<Reply>> replies = const {}]) => FakeApi({
  'refresh': [session(1)],
  'logout': [(204, null)],
  'sync': [
    page(accounts: [walletJson('a', 'BCA')]),
  ],
  'GET sessions': [
    people([
      _device('1', 'Dart/3.13 (dart:io)', current: true),
      _device('2', _windows),
    ]),
  ],
  'export': [
    (200, {'profile': profile(), 'accounts': <Object>[]}),
  ],
  ...replies,
});

class _Saved {
  final files = <String, String>{};
  bool accepts = true;
}

Future<_Saved> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/akun',
  MemoryTokenStore? store,
  MemoryDevice? device,
  double width = 390,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final saved = _Saved();
  await tester.pumpWidget(
    ArtaRoot(
      overrides: [
        ...fakeOverrides(
          api,
          store ?? MemoryTokenStore('refresh-0', '1'),
          device,
        ),
        saveFileProvider.overrideWithValue((name, bytes) async {
          if (saved.accepts) saved.files[name] = utf8.decode(bytes);
          return saved.accepts;
        }),
      ],
    ),
  );
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider)
      .go(path);
  await tester.pumpAndSettle();
  return saved;
}

Finder _button(String label) => find.widgetWithText(FilledButton, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('names a device after what it says about itself', () {
    String name(String userAgent) =>
        Device.fromJson(_device('1', userAgent)).name;
    expect(name('Dart/3.13 (dart:io)'), 'Aplikasi Android');
    expect(name(_windows), 'Chrome di Windows');
    expect(name('$_windows Edg/143.0.0.0'), 'Edge di Windows');
    expect(
      name(
        'Mozilla/5.0 (iPhone; CPU iPhone OS 26_1 like Mac OS X) '
        'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.1 Mobile/15E148 '
        'Safari/604.1',
      ),
      'Safari di iPhone',
    );
    expect(
      name(
        'Mozilla/5.0 (Linux; Android 16; K) AppleWebKit/537.36 (KHTML, like '
        'Gecko) SamsungBrowser/29.0 Chrome/136.0.0.0 Mobile Safari/537.36',
      ),
      'Samsung Internet di Android',
    );
    expect(name('curl/8.0'), 'Perangkat tidak dikenal');
    expect(name(''), 'Perangkat tidak dikenal');
  });

  testWidgets('shows the devices and signs one out', (tester) async {
    final api = _api({
      'DELETE 2': [offline, (204, null)],
    });
    await _open(tester, api);
    await _tap(tester, find.text('Perangkat'));
    expect(find.text('Aplikasi Android'), findsOneWidget);
    expect(find.text('Perangkat ini'), findsOneWidget);

    // This device has Keluar for that.
    await _tap(tester, find.text('Aplikasi Android'));
    expect(_button('Ya, keluarkan'), findsNothing);

    await _tap(tester, find.text('Chrome di Windows'));
    await _tap(tester, _button('Ya, keluarkan'));
    expect(find.textContaining('Tidak bisa tersambung'), findsOneWidget);
    await _tap(tester, _button('Ya, keluarkan'));
    expect(find.text('Chrome di Windows'), findsNothing);
    expect(find.text('Anda hanya masuk di perangkat ini.'), findsOneWidget);
    expect(api.to('2').last.method, 'DELETE');
  });

  testWidgets('the devices can fail to load, and load again', (tester) async {
    await _open(
      tester,
      _api({
        'GET sessions': [
          offline,
          people([_device('1', _windows, current: true)]),
        ],
      }),
      path: '/akun/perangkat',
    );
    expect(find.textContaining('Tidak bisa tersambung'), findsOneWidget);
    await _tap(tester, _button('Coba lagi'));
    expect(find.text('Perangkat ini'), findsOneWidget);
  });

  testWidgets('asks before anything goes to AI, and can withdraw', (
    tester,
  ) async {
    final agreed = {...profile(), 'ai_enabled': true};
    final api = _api({
      'ai-consent': [
        offline,
        (200, agreed),
        (200, {...agreed, 'web_search_enabled': true}),
        (200, profile()),
      ],
    });
    // Also with large letters on a small phone.
    await _open(tester, api, path: '/tanya', width: 360, textScale: 1.6);
    expect(api.to('ai-consent'), isEmpty);
    expect(find.text('AI belum disetujui'), findsOneWidget);
    for (final said in [
      'semua catatan',
      'Yang dipakai sekarang',
      'Penghasilan ke depan',
      'isi Jeda beli',
      'OpenRouter',
      'bukan nasihat',
    ]) {
      await tester.scrollUntilVisible(find.textContaining(said), 200);
    }

    final agree = _button('Setujui pemakaian AI');
    await _tap(tester, agree);
    expect(find.textContaining('Tidak bisa tersambung'), findsOneWidget);
    expect(agree, findsOneWidget, reason: 'nothing changed');
    await _tap(tester, agree);
    expect(find.text('Contoh pertanyaan'), findsOneWidget);

    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider)
        .go('/akun/ai');
    await tester.pumpAndSettle();
    expect(find.text('Anda sudah menyetujui AI'), findsOneWidget);
    // Searching the web is a choice of its own, and off at first.
    final web = find.byType(Switch);
    await tester.scrollUntilVisible(web, 200);
    expect(tester.widget<Switch>(web).value, isFalse);
    await _tap(tester, web);
    expect(tester.widget<Switch>(web).value, isTrue);
    await _tap(tester, _button('Cabut persetujuan'));
    await tester.scrollUntilVisible(
      find.text('AI belum disetujui'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      [for (final sent in api.to('ai-consent')) (sent.method, sent.data)]
          .toString(),
      '[(PUT, {enabled: true}), (PUT, {enabled: true}), '
      '(PUT, {enabled: true, web_search: true}), (PUT, {enabled: false})]',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('hands over all data as one file', (tester) async {
    final api = _api();
    final saved = await _open(tester, api);
    saved.accepts = false;
    await _tap(tester, find.text('Unduh data'));
    await _tap(tester, _button('Unduh'));
    // Closed the save dialog: the sheet stays, and nothing claims success.
    expect(_button('Unduh'), findsOneWidget);
    saved.accepts = true;
    await _tap(tester, _button('Unduh'));
    expect(find.text('Data Anda sudah diunduh.'), findsOneWidget);
    expect(saved.files.keys.single, matches(r'^arta-\d{4}-\d\d-\d\d\.json$'));
    expect(
      (jsonDecode(saved.files.values.single) as Map)['profile'],
      profile(),
    );
  });

  testWidgets('hands over nothing while the server misses a change', (
    tester,
  ) async {
    final api = _api({
      'PATCH a': [failure(422, 'validation_failed', 'Ditolak.')],
    });
    final saved = await _open(tester, api, path: '/dompet/a');
    await _tap(tester, _button('Ubah'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Nama'), 'BCA 2');
    await _tap(tester, _button('Simpan'));
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider)
        .go('/akun');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Unduh data'));
    await _tap(tester, _button('Unduh'));
    expect(find.textContaining('belum sampai ke server'), findsOneWidget);
    expect(saved.files, isEmpty);
    expect(api.to('export'), isEmpty);
  });

  testWidgets('deletes the account only with the right password', (
    tester,
  ) async {
    final api = _api({
      'DELETE me': [_wrong, (204, null)],
    });
    final store = MemoryTokenStore('refresh-0', '1');
    final device = MemoryDevice();
    await _open(tester, api, store: store, device: device);
    await _tap(tester, find.text('Hapus akun'));
    await _tap(tester, _button('Hapus permanen'));
    expect(find.text('Isi password Anda.'), findsOneWidget);
    expect(api.to('me'), isEmpty);

    final field = find.widgetWithText(TextFormField, 'Password');
    await tester.enterText(field, 'salah');
    await _tap(tester, _button('Hapus permanen'));
    expect(find.text('Password salah.'), findsOneWidget);
    // One attempt is one request: the server counts them.
    expect(api.to('me'), hasLength(1));
    var local = await device.open('1');
    expect(await local.select(local.serverRows).get(), isNotEmpty);
    expect(store.token, isNotNull);

    await tester.enterText(field, 'rahasia sekali');
    await _tap(tester, _button('Hapus permanen'));
    expect(api.to('me').last.data, {'password': 'rahasia sekali'});
    expect(find.text('Akun dan data Anda sudah dihapus.'), findsOneWidget);
    expect(_button('Masuk'), findsOneWidget);
    expect(store.token, isNull);
    local = await device.open('1');
    expect(await local.select(local.serverRows).get(), isEmpty);
    expect(await local.select(local.facts).get(), isEmpty);
  });

  testWidgets('the admin sees no way to delete their account', (tester) async {
    await _open(
      tester,
      _api({
        'sync': [
          page(admin: true, accounts: [walletJson('a', 'BCA')]),
        ],
        'registrations': [people([])],
      }),
    );
    await tester.scrollUntilVisible(
      find.text('Keluar'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Hapus akun'), findsNothing);
  });

  testWidgets(
    'the privacy policy opens before signing in, and keeps the form',
    (tester) async {
      await _open(tester, _api(), path: '/daftar', store: MemoryTokenStore());
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama'),
        'Budi',
      );
      await _tap(tester, find.text('Kebijakan privasi'));
      expect(find.text('Yang disimpan'), findsOneWidget);
      await _tap(tester, find.byTooltip('Kembali'));
      expect(find.text('Budi'), findsOneWidget);
    },
  );

  testWidgets('the privacy policy opens from Akun and from its address', (
    tester,
  ) async {
    await _open(tester, _api());
    await _tap(tester, find.text('Kebijakan privasi'));
    await _tap(tester, find.byTooltip('Kembali'));
    expect(find.text('Profil dan periode'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _open(tester, _api(), path: '/privasi');
    await _tap(tester, find.byTooltip('Kembali'));
    expect(find.text('Halo, Budi'), findsOneWidget);
  });

  testWidgets('meets tap target and label guidelines, also at 200% text', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final scale in [1.0, 2.0]) {
      for (final path in ['/akun', '/akun/ai', '/akun/perangkat', '/privasi']) {
        await tester.pumpWidget(const SizedBox());
        await _open(tester, _api(), path: path, textScale: scale);
        expect(tester.takeException(), isNull, reason: '$path at $scale');
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
    }
    semantics.dispose();
  });
}
