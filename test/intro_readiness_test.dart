import 'package:arta/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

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

String _path(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider)
        .state
        .uri
        .path;

Future<void> _go(WidgetTester tester, String path) async {
  ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider)
      .go(path);
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  MemoryTokenStore? store,
  MemoryIntroStore? intro,
}) async {
  // Tall enough to build every row.
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 1400);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    artaWith(api, store ?? MemoryTokenStore(), null, intro),
  );
  await tester.pumpAndSettle();
}

FakeApi _signedIn(Reply sync, [Map<String, List<Reply>> replies = const {}]) =>
    FakeApi({
      'refresh': [session(1)],
      'sync': [sync],
      ...replies,
    });

/// A page of /sync with [me] in it.
Reply _with(Map<String, Object?> me, Reply page) => (
  page.$1,
  {
    ...page.$2! as Map<String, Object?>,
    'me': {...profile(), ...me},
  },
);

void main() {
  testWidgets('introduces ARTA once, before signing in', (tester) async {
    final intro = MemoryIntroStore(seen: false);
    await _open(tester, FakeApi({}), intro: intro);
    expect(_path(tester), '/kenalan');
    expect(find.text('Ke mana uang Anda pergi?'), findsOneWidget);
    expect(find.text('Kembali'), findsNothing);

    await _tap(tester, _button('Lanjut'));
    expect(find.text('Mulai dari dompet'), findsOneWidget);
    await tester.fling(
      find.text('Mulai dari dompet'),
      const Offset(300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Ke mana uang Anda pergi?'), findsOneWidget);
    // In a single jump, as a quick finger or mouse does.
    final swipe = await tester.startGesture(const Offset(330, 400));
    await swipe.moveBy(const Offset(-280, 0));
    await swipe.up();
    await tester.pumpAndSettle();
    expect(find.text('Mulai dari dompet'), findsOneWidget);
    await _tap(tester, find.text('Kembali'));
    for (var i = 0; i < 5; i++) {
      await _tap(tester, _button('Lanjut'));
    }
    expect(find.text('Lewati'), findsNothing);
    expect(intro.seen, isFalse);
    await _tap(tester, _button('Buat akun'));
    expect(_path(tester), '/daftar');
    expect(intro.seen, isTrue);

    // Not again, but it can still be read.
    await tester.pumpWidget(const SizedBox());
    await _open(tester, FakeApi({}), intro: intro);
    expect(_path(tester), '/masuk');
    await _tap(tester, find.text('Kenalan dengan ARTA'));
    await _tap(tester, find.text('Lewati'));
    expect(_path(tester), '/masuk');
  });

  testWidgets('does not introduce ARTA to who was already signed in', (
    tester,
  ) async {
    final intro = MemoryIntroStore(seen: false);
    await _open(
      tester,
      _signedIn(page(accounts: [walletJson('a', 'BCA')])),
      store: MemoryTokenStore('refresh-0', '1'),
      intro: intro,
    );
    expect(find.text('Halo, Budi'), findsOneWidget);
    expect(intro.seen, isTrue);

    await _go(tester, '/akun');
    await _tap(tester, find.text('Cara memakai ARTA'));
    expect(find.text('Buat akun'), findsNothing);
    for (var i = 0; i < 5; i++) {
      await _tap(tester, _button('Lanjut'));
    }
    await _tap(tester, _button('Lengkapi data saya'));
    expect(_path(tester), '/akun/maxxing');
  });

  testWidgets('shows what is missing and why, and fills it in', (tester) async {
    final accounts = [walletJson('a', 'BCA')];
    final api = _signedIn(page(accounts: accounts), {
      'me': [
        (
          200,
          {
            ...profile(),
            'marital_status': 'single',
            'has_children': false,
            'plans_children': false,
            'supports_others': true,
            'employment': 'contract',
            'living_cost': 1500000,
          },
        ),
      ],
    });
    await _open(tester, api, store: MemoryTokenStore('refresh-0', '1'));
    await _go(tester, '/akun');
    expect(find.text('8 data penting belum terisi'), findsOneWidget);
    await _tap(tester, find.text('ARTA Maxxing'));
    expect(find.text('1 dari 9 terisi'), findsOneWidget);
    expect(find.text('1 dompet'), findsOneWidget);
    expect(find.textContaining('butuh dana darurat yang'), findsOneWidget);

    // The server keeps what was sent, also for the sync that follows.
    api.replies['sync'] = [
      _with({
        'marital_status': 'single',
        'has_children': false,
        'plans_children': false,
        'supports_others': true,
        'employment': 'contract',
        'living_cost': 1500000,
      }, page(accounts: accounts, cursor: '2')),
    ];
    await _tap(tester, find.text('Pekerjaan'));
    await _tap(tester, find.text('Lajang'));
    await _tap(tester, find.text('Belum berencana'));
    await _tap(tester, find.text('Ya'));
    await _tap(tester, find.text('Karyawan kontrak'));
    final cost = find.widgetWithText(TextFormField, 'Biaya hidup sebulan');
    await tester.ensureVisible(cost);
    await tester.enterText(cost, '1500000');
    final income = find.widgetWithText(
      TextFormField,
      'Penghasilan ke depan, opsional',
    );
    await tester.ensureVisible(income);
    await tester.enterText(income, ' Kontrak sampai Juni ');
    await _tap(tester, _button('Simpan'));
    expect(api.to('me').single.data, {
      'marital_status': 'single',
      'has_children': false,
      'plans_children': false,
      'supports_others': true,
      'employment': 'contract',
      'living_cost': 1500000,
      'income_note': 'Kontrak sampai Juni',
    });
    expect(find.text('5 dari 9 terisi'), findsOneWidget);
    expect(find.text('Lajang, belum berencana punya anak'), findsOneWidget);
    expect(find.text('Karyawan kontrak'), findsOneWidget);
  });

  testWidgets('counts the salary, the goals and the birthday', (tester) async {
    await _open(
      tester,
      _signedIn(
        _with(
          {
            'marital_status': 'married',
            'has_children': true,
            'supports_others': false,
            'employment': 'employee',
            'birth_date': '1998-02-28',
            'age': 28,
            'living_cost': 1500000,
          },
          page(
            accounts: [
              walletJson('a', 'BCA'),
              debtJson('b', 'Paylater', balance: -100000),
            ],
            recurring: [
              recurringJson(
                'r',
                type: 'income',
                amount: 5000000,
                merchant: 'Gaji',
                due: '2027-01-25',
              ),
            ],
            goals: [
              goalJson('g', 'Laptop'),
              goalJson('old', 'Sepeda', status: 'achieved'),
              goalJson('d', 'Dana darurat', kind: 'emergency', target: null),
            ],
          ),
        ),
      ),
      store: MemoryTokenStore('refresh-0', '1'),
    );
    await _go(tester, '/akun/maxxing');
    for (final line in [
      '9 dari 9 terisi',
      '1 dompet, 1 utang',
      'Rp5.000.000, berulang',
      'Rp1.500.000',
      'Menikah, punya anak',
      'Laptop',
      '28 Feb 1998',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(find.text('Belum terisi'), findsNothing);
    await _tap(tester, find.text('Gaji atau pemasukan'));
    expect(find.text('5.000.000'), findsOneWidget);
  });

  testWidgets('starts a salary as income that comes back', (tester) async {
    await _open(
      tester,
      _signedIn(page(accounts: [walletJson('a', 'BCA')])),
      store: MemoryTokenStore('refresh-0', '1'),
    );
    await _go(tester, '/akun/maxxing');
    await _tap(tester, find.text('Gaji atau pemasukan'));
    expect(find.text('Masuk ke'), findsOneWidget);
  });

  testWidgets('both screens fit 200% text and meet the guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(
      tester,
      _signedIn(page(accounts: [walletJson('a', 'BCA')])),
      store: MemoryTokenStore('refresh-0', '1'),
    );
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpAndSettle();
    Future<void> check(String reason) async {
      expect(tester.takeException(), isNull, reason: reason);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }

    await _go(tester, '/akun/maxxing');
    await check('maxxing');
    await _tap(tester, find.text('Pekerjaan'));
    await check('sheet');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await _go(tester, '/kenalan');
    for (var i = 0; i < 6; i++) {
      await check('kenalan $i');
      if (i < 5) await _tap(tester, _button('Lanjut'));
    }
    handle.dispose();
  });
}
