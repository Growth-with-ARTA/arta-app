import 'package:arta/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _sent = (202, {'status': 'email_sent'});

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  MemoryTokenStore? store,
  String? path,
}) async {
  await tester.pumpWidget(artaWith(api, store ?? MemoryTokenStore()));
  await tester.pumpAndSettle();
  if (path != null) {
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider)
        .go(path);
    await tester.pumpAndSettle();
  }
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Finder _button(String label) => find.widgetWithText(FilledButton, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  // In the middle, away from the pill at the bottom.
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

Future<void> _signIn(WidgetTester tester) async {
  await tester.enterText(_field('Email'), ' budi@example.com ');
  await tester.enterText(_field('Password'), 'rahasia sekali');
  await _tap(tester, _button('Masuk'));
}

void main() {
  testWidgets('signs in, then out again', (tester) async {
    final store = MemoryTokenStore();
    final api = FakeApi({
      'login': [session(1)],
      'logout': [(204, null)],
      'sync': [
        page(accounts: [walletJson('a', 'BCA')]),
      ],
    });
    await _open(tester, api, store: store);
    expect(_button('Masuk'), findsOneWidget);

    await _tap(tester, _button('Masuk'));
    expect(find.text('Isi email Anda.'), findsOneWidget);
    expect(api.requests, isEmpty);

    await _signIn(tester);
    expect(api.to('login').single.data, {
      'email': 'budi@example.com',
      'password': 'rahasia sekali',
    });
    expect(find.text('Halo, Budi'), findsOneWidget);
    expect(store.token, 'refresh-1');

    await _tap(tester, find.byTooltip('Akun'));
    await _tap(tester, find.text('Keluar'));
    expect(store.token, isNotNull);
    await _tap(tester, find.text('Ya, keluar'));
    expect(_button('Masuk'), findsOneWidget);
    expect(store.token, isNull);
  });

  testWidgets('explains why signing in did not work', (tester) async {
    final api = FakeApi({
      'login': [
        failure(401, 'invalid_credentials', 'Email atau password salah.'),
        failure(403, 'account_pending', 'Menunggu.'),
      ],
    });
    await _open(tester, api);
    await _signIn(tester);
    expect(find.text('Email atau password salah.'), findsOneWidget);

    await tester.enterText(_field('Password'), 'rahasia sekali!');
    await tester.pumpAndSettle();
    expect(find.text('Email atau password salah.'), findsNothing);

    await _tap(tester, _button('Masuk'));
    expect(find.text('Menunggu persetujuan'), findsOneWidget);
  });

  testWidgets('an unverified account can ask for a new link', (tester) async {
    final api = FakeApi({
      'login': [failure(403, 'email_unverified', 'Belum.')],
      'resend-verification': [_sent],
    });
    await _open(tester, api);
    await _signIn(tester);
    expect(find.text('Periksa email Anda'), findsOneWidget);

    await _tap(tester, _button('Kirim ulang tautan'));
    expect(api.to('resend-verification').single.data, {
      'email': 'budi@example.com',
    });
    expect(find.textContaining('tautan baru sedang dikirim'), findsOneWidget);
  });

  testWidgets('registers and shows server messages on the fields', (
    tester,
  ) async {
    final api = FakeApi({
      'register': [
        failure(422, 'validation_failed', 'Periksa lagi.', {
          'email': 'Tulis alamat email yang lengkap.',
        }),
        _sent,
      ],
    });
    await _open(tester, api);
    await _tap(tester, find.text('Belum punya akun? Daftar'));
    await tester.enterText(_field('Nama'), 'Budi');
    await tester.enterText(_field('Email'), 'budi');
    await tester.enterText(_field('Password'), 'pendek');
    await _tap(tester, _button('Daftar'));
    expect(find.text('Password minimal 10 karakter.'), findsOneWidget);
    expect(api.requests, isEmpty);

    await tester.enterText(_field('Password'), 'rahasia sekali');
    await _tap(tester, _button('Daftar'));
    expect(find.text('Tulis alamat email yang lengkap.'), findsOneWidget);

    await tester.enterText(_field('Email'), 'budi@example.com');
    await _tap(tester, _button('Daftar'));
    expect(find.text('Periksa email Anda'), findsOneWidget);
    expect(find.textContaining('budi@example.com'), findsWidgets);
  });

  testWidgets('verifies from the mail link', (tester) async {
    final api = FakeApi({
      'verify-email': [
        failure(401, 'invalid_credentials', 'Password salah.', {
          'password': 'Password salah.',
        }),
        (200, {'account_status': 'pending'}),
      ],
    });
    await _open(tester, api, path: '/verifikasi?token=abc');
    await tester.enterText(_field('Password'), 'salah');
    await _tap(tester, _button('Verifikasi'));
    expect(find.text('Password salah.'), findsOneWidget);

    await tester.enterText(_field('Password'), 'rahasia sekali');
    await _tap(tester, _button('Verifikasi'));
    expect(api.to('verify-email').last.data, {
      'token': 'abc',
      'password': 'rahasia sekali',
    });
    expect(find.text('Menunggu persetujuan'), findsOneWidget);
  });

  testWidgets('asks for a reset link, then sets the password', (tester) async {
    final api = FakeApi({
      'forgot-password': [_sent],
      'reset-password': [
        failure(400, 'invalid_token', 'Tautan ini tidak berlaku.'),
        (200, {'account_status': 'active'}),
      ],
    });
    await _open(tester, api);
    await _tap(tester, find.text('Lupa password?'));
    await tester.enterText(_field('Email'), 'budi@example.com');
    await _tap(tester, _button('Kirim tautan'));
    expect(find.textContaining('Kalau alamat ini terdaftar'), findsOneWidget);

    await _open(tester, api, path: '/atur-ulang?token=abc');
    await tester.enterText(_field('Password'), 'password baru saya');
    await _tap(tester, _button('Simpan password'));
    expect(find.text('Tautan ini tidak berlaku.'), findsOneWidget);
    expect(find.text('Minta tautan baru'), findsOneWidget);

    await _tap(tester, _button('Simpan password'));
    expect(find.textContaining('Password sudah diganti'), findsOneWidget);
    expect(_button('Masuk'), findsOneWidget);
  });

  testWidgets('a reset ends the session on this device without a scare', (
    tester,
  ) async {
    final store = MemoryTokenStore('refresh-0');
    final api = FakeApi({
      'refresh': [
        session(1),
        failure(401, 'invalid_session', 'Sesi Anda berakhir.'),
      ],
      'reset-password': [
        (200, {'account_status': 'active'}),
      ],
    });
    await _open(tester, api, store: store, path: '/atur-ulang?token=abc');
    await tester.enterText(_field('Password'), 'password baru saya');
    await _tap(tester, _button('Simpan password'));
    expect(_button('Masuk'), findsOneWidget);
    expect(find.textContaining('Password sudah diganti'), findsOneWidget);
    expect(find.text('Sesi Anda berakhir.'), findsNothing);
    expect(store.token, isNull);
  });

  testWidgets('guards every route', (tester) async {
    final signedOut = FakeApi({});
    await _open(tester, signedOut, path: '/');
    expect(_button('Masuk'), findsOneWidget);
    await _open(tester, signedOut, path: '/atur-ulang');
    expect(find.text('Lupa password'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    final signedIn = FakeApi({
      'refresh': [session(1)],
      'sync': [
        page(accounts: [walletJson('a', 'BCA')]),
      ],
    });
    final store = MemoryTokenStore('refresh-0');
    await _open(tester, signedIn, store: store, path: '/masuk');
    expect(find.text('Halo, Budi'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    // Mail links stay usable for someone who is signed in.
    await _open(tester, signedIn, store: store, path: '/verifikasi?token=abc');
    expect(_button('Verifikasi'), findsOneWidget);
  });

  testWidgets('every screen fits 200% text and meets the guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    for (final path in [
      '/masuk',
      '/daftar',
      '/verifikasi',
      '/verifikasi?token=abc',
      '/menunggu',
      '/lupa-password',
      '/atur-ulang?token=abc',
      '/kenalan',
    ]) {
      await _open(tester, FakeApi({}), path: path);
      expect(tester.takeException(), isNull, reason: path);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.pumpWidget(const SizedBox());
    }
    handle.dispose();
  });
}
