import 'package:arta/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

final _categories = [
  categoryJson('m', 'Makan & Minum'),
  categoryJson('h', 'Hiburan', bucket: 'wants'),
  categoryJson('g', 'Gaji', type: 'income', bucket: null),
];

FakeApi _api([Map<String, List<Reply>> replies = const {}]) => FakeApi({
  'refresh': [session(1)],
  'sync': [
    page(
      accounts: [walletJson('a', 'BCA'), debtJson('k', 'Kartu biru')],
      categories: _categories,
    ),
  ],
  ...replies,
});

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String? path,
  double width = 390,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(artaWith(api, MemoryTokenStore('refresh-0', '1')));
  await tester.pumpAndSettle();
  if (path == null) return;
  _router(tester).go(path);
  await tester.pumpAndSettle();
}

dynamic _router(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider);

Finder _button(String label) => find.widgetWithText(FilledButton, label);

Finder _field(String label) => find.widgetWithText(TextFormField, label);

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

void main() {
  testWidgets('welcomes a new account up to its first wallet', (tester) async {
    final api = _api({
      'sync': [page()],
      'me': [(200, profile()), (200, profile(startDay: 25))],
      'accounts': [offline],
    });
    await _open(tester, api);
    expect(find.text('Selamat datang'), findsOneWidget);
    await _tap(tester, _button('Mulai'));
    await _tap(tester, _button('Lanjut')); // nothing about themselves
    expect(api.to('me'), isEmpty);
    await _tap(tester, find.text('Kembali'));
    await _tap(tester, find.text('Wanita (Mba)'));
    await tester.enterText(_field('Tempat lahir (opsional)'), ' Bandung ');
    await _tap(tester, _button('Lanjut'));
    expect(api.to('me').single.data, {
      'gender': 'female',
      'birth_place': 'Bandung',
      'birth_date': '',
    });
    await _tap(tester, find.text('25'));
    expect(find.textContaining('tanggal 25 sampai 24'), findsOneWidget);
    await _tap(tester, _button('Lanjut'));
    expect(api.to('me').last.data, {'period_start_day': 25});

    await _tap(tester, _button('Tambah dompet'));
    await _tap(tester, _button('Simpan'));
    expect(find.text('Isi nama dompet.'), findsOneWidget);
    await tester.enterText(_field('Nama'), ' BCA ');
    await tester.enterText(_field('Saldo saat ini'), '1500000');
    expect(find.text('1.500.000'), findsOneWidget);
    await _tap(tester, _button('Simpan'));

    expect(find.text('BCA'), findsOneWidget);
    expect(find.text('Rp1.500.000'), findsOneWidget);
    final sent = api.to('accounts').first.data as Map;
    expect(sent['name'], 'BCA');
    expect(sent['opening_balance'], 1500000);
    expect(sent['role'], 'daily');

    await _tap(tester, _button('Selesai'));
    expect(find.text('Halo, Budi'), findsOneWidget);
    expect(find.textContaining('1 perubahan menunggu'), findsOneWidget);
  });

  testWidgets('the welcome can wait', (tester) async {
    await _open(
      tester,
      _api({
        'sync': [page()],
      }),
    );
    await _tap(tester, find.text('Nanti saja'));
    expect(find.text('Halo, Budi'), findsOneWidget);
    expect(find.textContaining('Belum ada dompet'), findsOneWidget);
    await _tap(tester, _button('Tambah dompet'));
    expect(_button('Simpan'), findsOneWidget);
  });

  testWidgets('keeps debts apart and shows them as what is left', (
    tester,
  ) async {
    await _open(tester, _api());
    expect(find.text('Uang Anda'), findsOneWidget);
    expect(find.text('Utang'), findsOneWidget);
    expect(find.text('Rp1.500.000'), findsOneWidget);
    expect(find.text('Rp250.000'), findsOneWidget);
    await _tap(tester, find.text('Kartu biru'));
    expect(find.text('Sisa utang'), findsOneWidget);
    expect(find.text('Selalu lunas tiap tagihan'), findsOneWidget);
    await _tap(tester, find.byTooltip('Kembali'));
    expect(_button('Tambah dompet'), findsOneWidget);
    expect(find.byTooltip('Kembali'), findsNothing); // a tab of its own
    await _tap(tester, find.bySemanticsLabel('Beranda'));
    expect(find.text('Halo, Budi'), findsOneWidget);
  });

  testWidgets('adds a debt as a negative balance', (tester) async {
    final api = _api({
      'accounts': [offline],
    });
    await _open(tester, api, path: '/dompet');
    await _tap(tester, _button('Tambah dompet'));
    await _tap(tester, find.text('Utang').last);
    await _tap(tester, find.text('KPR'));
    expect(find.text('Selalu lunas tiap tagihan'), findsNothing);
    await tester.enterText(_field('Nama'), 'Rumah');
    await tester.enterText(_field('Sisa utang saat ini'), '90000000');
    await _tap(tester, _button('Simpan'));
    final sent = api.to('accounts').first.data as Map;
    expect(sent['opening_balance'], -90000000);
    expect(sent['debt_type'], 'mortgage');
    expect(sent['counts_as_need'], true);
    expect(find.text('Rp90.000.000'), findsOneWidget);
    expect(find.text('Menunggu sinkron'), findsOneWidget);
  });

  testWidgets('changes only what was edited, and archives with undo', (
    tester,
  ) async {
    final api = _api({
      'PATCH a': [
        (200, walletJson('a', 'BCA Gaji', version: 2)),
        (200, walletJson('a', 'BCA Gaji', version: 3, archived: true)),
        (200, walletJson('a', 'BCA Gaji', version: 4)),
      ],
    });
    await _open(tester, api, path: '/dompet/a');
    await _tap(tester, _button('Ubah'));
    await tester.enterText(_field('Nama'), 'BCA Gaji');
    await _tap(tester, _button('Simpan'));
    await _tap(tester, _button('Arsipkan'));
    expect(_button('Pakai lagi'), findsOneWidget);
    await _tap(tester, find.text('Urungkan'));
    expect(_button('Arsipkan'), findsOneWidget);
    expect(api.to('a').map((r) => r.data), [
      {'name': 'BCA Gaji', 'version': 1},
      {'archived': true, 'version': 2},
      {'archived': false, 'version': 3},
    ]);
  });

  testWidgets('lets the user choose after a conflict', (tester) async {
    final api = _api({
      'PATCH a': [
        conflict(walletJson('a', 'Dari HP', version: 2)),
        (200, walletJson('a', 'Punya saya', version: 3)),
      ],
    });
    await _open(tester, api, path: '/dompet/a');
    await _tap(tester, _button('Ubah'));
    await tester.enterText(_field('Nama'), 'Punya saya');
    await _tap(tester, _button('Simpan'));
    expect(find.text('Di sini: Punya saya'), findsOneWidget);
    expect(find.text('Di perangkat lain: Dari HP'), findsOneWidget);
    expect(find.textContaining('Di sini: Rp'), findsNothing);

    // Beranda points at it.
    _router(tester).go('/');
    await tester.pumpAndSettle();
    await _tap(
      tester,
      find.bySemanticsLabel(RegExp('1 perubahan perlu Anda cek')),
    );
    await _tap(tester, _button('Pakai yang di sini'));
    expect(api.to('a').last.data, {'name': 'Punya saya', 'version': 2});
    expect(find.textContaining('perangkat lain'), findsNothing);
  });

  testWidgets('puts the list beside the detail on a wide screen', (
    tester,
  ) async {
    await _open(tester, _api(), path: '/dompet', width: 1280);
    expect(find.bySemanticsLabel('Tutup sidebar'), findsOneWidget);
    expect(find.text('Saldo'), findsOneWidget); // the first one, at once
    await _tap(tester, find.text('Kartu biru'));
    expect(find.text('Sisa utang'), findsOneWidget);
    expect(_button('Tambah dompet'), findsOneWidget);
  });

  testWidgets('lists, adds and archives categories', (tester) async {
    final api = _api({
      'categories': [
        (201, categoryJson('b', 'Olahraga', bucket: 'wants', order: 9)),
      ],
      'PATCH m': [
        (200, categoryJson('m', 'Makan & Minum', version: 2, archived: true)),
      ],
    });
    await _open(tester, api, path: '/akun/kategori');
    for (final group in ['Kebutuhan', 'Keinginan', 'Pemasukan']) {
      expect(find.text(group), findsOneWidget);
    }
    await _tap(tester, _button('Tambah kategori'));
    await tester.enterText(_field('Nama'), 'Olahraga');
    await _tap(tester, find.text('Keinginan').last);
    await _tap(tester, _button('Simpan'));
    expect((api.to('categories').single.data as Map)..remove('id'), {
      'name': 'Olahraga',
      'type': 'expense',
      'bucket': 'wants',
    });
    await _tap(tester, find.text('Makan & Minum'));
    await _tap(tester, _button('Arsipkan'));
    expect(find.text('Arsip'), findsOneWidget);
  });

  testWidgets('changes the profile, and says so when it cannot', (
    tester,
  ) async {
    final api = _api({
      'me': [offline, (200, profile(startDay: 5))],
    });
    await _open(tester, api, path: '/akun');
    expect(find.textContaining('1 Des 2026 – 31 Des 2026'), findsOneWidget);
    await _tap(tester, find.text('Profil dan periode'));
    await _tap(tester, find.text('5'));
    await _tap(tester, _button('Simpan'));
    expect(_button('Simpan'), findsOneWidget, reason: 'still open');
    await _tap(tester, _button('Simpan'));
    expect(find.text('Profil tersimpan.'), findsOneWidget);
    expect(api.to('overview'), hasLength(2), reason: 'about a new period');
  });

  testWidgets('warns before signing out with unsent changes', (tester) async {
    final api = _api({
      'PATCH a': [offline],
      'logout': [(204, null)],
    });
    await _open(tester, api, path: '/dompet/a');
    await _tap(tester, _button('Arsipkan'));
    _router(tester).go('/akun');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Keluar'));
    expect(find.textContaining('1 perubahan belum sampai'), findsOneWidget);
    await _tap(tester, _button('Batal'));
    expect(find.text('Kategori'), findsOneWidget);
    await _tap(tester, find.text('Keluar'));
    await _tap(tester, _button('Keluar dan buang'));
    expect(_button('Masuk'), findsOneWidget);
  });

  testWidgets('every new screen fits 200% text and meets the guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    Future<void> check(String what) async {
      expect(tester.takeException(), isNull, reason: what);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }

    final big = page(
      accounts: [
        walletJson(
          'a',
          'Tabungan bersama keluarga besar',
          balance: 999999999999,
        ),
        debtJson('k', 'Kartu biru'),
      ],
      categories: _categories,
      transactions: [
        transactionJson(
          't',
          type: 'transfer',
          to: 'k',
          category: null,
          amount: 999999999999,
          fee: 1000,
        ),
        transactionJson(
          'u',
          merchant: 'Warung dengan nama yang panjang sekali',
        ),
      ],
    );
    for (final path in [
      '/',
      '/dompet',
      '/dompet/k',
      '/akun/kategori',
      '/transaksi',
      '/transaksi/t',
    ]) {
      await _open(
        tester,
        _api({
          'sync': [big],
        }),
        path: path,
        width: 360,
      );
      await check(path);
      if (path == '/dompet') {
        await _tap(tester, _button('Tambah dompet'));
        await check('form');
        await _tap(tester, find.text('Utang').last);
        await check('debt form');
      }
      if (path == '/dompet/k') {
        await _tap(tester, _button('Cocokkan saldo'));
        await check('reconcile');
      }
      if (path == '/transaksi') {
        await _tap(tester, find.byTooltip('Filter'));
        await check('filter');
        await _tap(tester, _button('Lihat 2 transaksi'));
        await tester.tap(find.byTooltip('Catat'));
        await tester.pumpAndSettle();
        await check('record');
        await _tap(tester, find.text('Transfer').last);
        await check('record a transfer');
      }
      await tester.pumpWidget(const SizedBox());
    }
    await _open(
      tester,
      _api({
        'sync': [page()],
      }),
      width: 360,
    );
    await check('welcome');
    await _tap(tester, _button('Mulai'));
    await check('person');
    await _tap(tester, _button('Lanjut'));
    await check('period');
    handle.dispose();
  });
}
