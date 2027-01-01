import 'package:arta/app/router.dart';
import 'package:arta/core/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fakes.dart';

/// On the second step: a debt, a goal, and one more goal from the wants.
final _second = allocationReply(
  step: 2,
  income: (9100000, 'average', 8500000, 9100000),
  needs: (4346000, 48, 'average', 4346000, 2550000),
  wants: (2730000, 30, 'share'),
  savings: (2024000, 22),
  recorded: (4396000, 710000, -50000),
  rows: [
    ('savings', 'debt', 'installment', 'm', 300000, 300000),
    ('savings', 'debt', 'smallest_debt', 'm', 500000, 500000),
    ('savings', 'goal', 'goal_target', 'l', 1224000, 7400000),
    ('wants', 'goal', 'goal_estimate', 'h', 571429, 571429),
    ('wants', 'free', 'remainder', null, 2158571, 2158571),
  ],
);

final _now = DateTime.now();
final _month = monthOf(DateTime(_now.year, _now.month));
final _nextMonth = monthOf(DateTime(_now.year, _now.month + 1));

/// This month, with a bill of the paylater and living costs typed in.
Reply _january({
  (int, int) now = (1200000, 1200000),
  bool arrived = true,
  int paid = 0,
  (String, String)? period,
  List<(String, String, String, String?, int, int)> rows = const [
    ('savings', 'debt', 'smallest_debt', 'p', 1200000, 1200000),
  ],
}) => allocationReply(
  period:
      period ??
      (
        apiDate(DateTime(_now.year, _now.month)),
        apiDate(DateTime(_now.year, _now.month + 1, 0)),
      ),
  income: (4000000, arrived ? 'recorded' : 'average', 4000000, 4000000),
  arrived: arrived,
  needs: (1680000, 42, 'recurring', 0, 180000),
  needsMore: {'source': 'living_cost', 'living_cost': 1500000, 'periods': 0},
  wants: (1120000, 28, 'installments'),
  savings: (1200000, 30),
  now: now,
  billsPaid: rows.length == 1 && rows.single.$2 == 'debt' ? {'p': paid} : {},
  rows: rows,
);

FakeApi _api(
  Reply allocation, {
  List<Map<String, Object?>> transactions = const [],
}) => FakeApi({
  'refresh': [session(1)],
  'sync': [
    page(
      transactions: transactions,
      accounts: [
        walletJson('a', 'BCA'),
        debtJson('m', 'Cicilan Motor'),
        debtJson('p', 'Paylater', type: 'paylater', balance: -1200000),
      ],
      goals: [goalJson('l', 'Laptop'), goalJson('h', 'Liburan', priority: 3)],
    ),
  ],
  'allocation': [allocation],
});

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/wawasan/rencana-alokasi',
  MemoryDevice? device,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 4200);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    artaWith(api, MemoryTokenStore('refresh-0', '1'), device),
  );
  await tester.pumpAndSettle();
  _router(tester).go(path);
  await tester.pumpAndSettle();
}

GoRouter _router(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider);

Future<void> main() async {
  // The names of the months are in the list of cases.
  await initializeDateFormatting('id_ID');

  testWidgets('opens from Wawasan and says why for each amount', (
    tester,
  ) async {
    await _open(tester, _api(_second), path: '/wawasan');
    await tester.tap(find.text('Saran tabungan Rp2.024.000 per periode'));
    await tester.pumpAndSettle();

    for (final line in [
      'Rencana Desember',
      'Rp9.100.000',
      'Rp4.346.000',
      '48%',
      'Rp2.730.000',
      '30%',
      'Rp2.024.000',
      '22%',
      'Rata-rata periode lalu, karena lebih besar dari yang tercatat',
      'Sudah tercatat Rp4.396.000',
      'Sudah terpakai Rp710.000',
      'Sudah tercatat −Rp50.000',
      'Cicilan rutin per periode.',
      'Dilunasi mulai dari sisa terkecil. Butuh Rp500.000 di luar cicilan '
          'rutin.',
      'Kurang Rp7.400.000 dari targetnya.',
      'Estimasi Rp571.429 per periode sampai tenggatnya.',
      'Sisa bagian keinginan, bebas Anda pakai.',
      'Laptop',
      'Liburan',
      'Rp1.224.000',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(find.text('Cicilan Motor'), findsNWidgets(2));
    expect(find.textContaining('Data belum lengkap'), findsNothing);
    expect(find.textContaining('bukan nasihat keuangan'), findsOneWidget);
    // This server does not say what can be moved today.
    expect(find.text('Bisa dipindahkan sekarang'), findsNothing);

    await tester.tap(find.text('Dari mana angka ini'));
    await tester.pumpAndSettle();
    for (final line in [
      'Rp8.500.000',
      'Kebutuhan adalah rata-rata 3 periode lalu.',
      'Keinginan paling banyak 30% dari pemasukan.',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }

    await tester.tap(find.text('Tangga 2 menentukan urutannya'));
    await tester.pumpAndSettle();
    expect(_router(tester).state.uri.path, '/wawasan/7-tangga');
  });

  testWidgets('names the order of the later steps', (tester) async {
    await _open(
      tester,
      _api(
        allocationReply(
          periods: 1,
          step: 4,
          income: (10000000, 'recorded', 10000000, 9000000),
          needs: (6000000, 60, 'average', 6000000, 5000000),
          wants: (2000000, 20, 'savings'),
          savings: (2000000, 20),
          rows: [
            ('savings', 'investment', 'invest_fifth', null, 2000000, 2000000),
            ('savings', 'investment', 'remainder', null, 1, 1),
            ('wants', 'free', 'remainder', null, 2000000, 2000000),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Dari mana angka ini'));
    await tester.pumpAndSettle();
    for (final line in [
      'Yang sudah tercatat',
      'Keinginan adalah sisa setelah kebutuhan dan 20% untuk tabungan, paling '
          'banyak 30% dari pemasukan.',
      '20% dari pemasukan, yaitu Rp2.000.000.',
      'Investasi tambahan',
      'Data belum lengkap, baru 1 dari 3 periode.',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    // The part itself says it already when no goal takes from it.
    expect(find.text('Pembagian keinginan'), findsNothing);
  });

  testWidgets('says what is short without judging', (tester) async {
    await _open(
      tester,
      _api(
        allocationReply(
          income: (1000000, 'average', 0, 1000000),
          needs: (1200000, 120, 'average', 1200000, 0),
          wants: (0, 0, 'savings'),
          needsShort: 200000,
          installmentsShort: 50000,
          rows: [('savings', 'debt', 'installment', 'm', 0, 50000)],
        ),
      ),
    );
    expect(
      find.textContaining('Kebutuhan melebihi pendapatan Rp200.000'),
      findsOneWidget,
    );
    expect(
      find.text('Cicilan dan tagihan belum tertutup Rp50.000.'),
      findsOneWidget,
    );
    expect(
      find.text('Cicilan rutin Rp50.000, belum tertutup seluruhnya.'),
      findsOneWidget,
    );
    expect(find.textContaining('agal'), findsNothing);
  });

  testWidgets('has no plan without any income', (tester) async {
    await _open(tester, _api(allocationReply(periods: 2)));
    expect(
      find.textContaining('belum ada pemasukan yang tercatat'),
      findsOneWidget,
    );
    await tester.tap(find.text('Catat pemasukan'));
    await tester.pumpAndSettle();
    expect(find.text('Nominal'), findsWidgets);
  });

  testWidgets('asks what living costs, and shows the plan right there', (
    tester,
  ) async {
    final api = _api(
      allocationReply(periods: 0),
      transactions: [transactionJson('i', type: 'income', category: null)],
    );
    api.replies['me'] = [
      offline,
      (200, {...profile(), 'living_cost': 1500000}),
    ];
    await _open(tester, api);
    expect(find.text('Berapa biaya hidup Anda sebulan?'), findsOneWidget);
    final save = find.text('Simpan dan lihat rencana');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Isi perkiraannya.'), findsOneWidget);
    expect(api.to('me'), isEmpty);

    await tester.enterText(find.byType(TextFormField), '1500000');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Isian Anda tetap ada di sini.'),
      findsOneWidget,
    );
    expect(find.text('1.500.000'), findsOneWidget);

    api.replies['allocation'] = [_january()];
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(api.to('me').last.data, {'living_cost': 1500000});
    expect(find.text('Bisa dipindahkan sekarang'), findsOneWidget);
    expect(save, findsNothing);
  });

  testWidgets('says that the plan is on its way, not that income is missing', (
    tester,
  ) async {
    final api = _api(
      allocationReply(periods: 0),
      transactions: [transactionJson('i', type: 'income', category: null)],
    );
    api.replies['me'] = [
      (200, {...profile(), 'living_cost': 1500000}),
    ];
    await _open(tester, api);
    await tester.enterText(find.byType(TextFormField), '1500000');
    // Saved, and then the connection is gone.
    api.replies['sync'] = [offline];
    await tester.tap(find.text('Simpan dan lihat rencana'));
    await tester.pumpAndSettle();
    expect(find.text('Catat pemasukan'), findsNothing);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('puts the bill of the period first', (tester) async {
    await _open(tester, _api(_january()));
    for (final line in [
      'Bisa dipindahkan sekarang',
      'Lunasi Paylater dulu. Uang harian Anda cukup, setelah disisihkan untuk '
          'kebutuhan bulan ini.',
      'Gaji sudah masuk',
      'Tagihan bulan ini selalu didahulukan',
      'Tagihan sejak awal $_month. Belanja baru masuk tagihan berikutnya.',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    await tester.tap(find.text('Dari mana angka ini'));
    await tester.pumpAndSettle();
    expect(
      find.text('Kebutuhan adalah jumlah keduanya, Rp1.680.000.'),
      findsOneWidget,
    );
    expect(find.text('Ubah biaya hidup'), findsOneWidget);

    await tester.tap(find.text('Catat pembayaran Paylater'));
    await tester.pumpAndSettle();
    expect(find.text('1.200.000'), findsOneWidget);
    expect(find.text('Paylater'), findsWidgets);
  });

  for (final (name, reply, says, button) in [
    (
      'a part when the daily money is short',
      _january(now: (500000, 500000)),
      'Bayar sebagian Paylater dulu. Sisanya Rp700.000, menunggu uang harian '
          'cukup.',
      'Catat pembayaran Paylater',
    ),
    (
      'nothing when the needs still have to come',
      _january(now: (0, 0)),
      'Uang harian Anda terpakai untuk kebutuhan yang belum terjadi bulan ini. '
          'Belum ada yang perlu dipindahkan.',
      null,
    ),
    (
      'done when the bill is paid',
      _january(now: (0, 0), paid: 1200000),
      'Paylater lunas Rp1.200.000. Tidak ada lagi yang perlu dipindahkan '
          'sampai $_nextMonth.',
      null,
    ),
    (
      'the bill when the savings went elsewhere',
      _january(now: (2000000, 0)),
      'Bagian utang dan tabungan bulan ini sudah terpakai, sedangkan tagihan '
          'Paylater masih Rp1.200.000.',
      'Catat pembayaran Paylater',
    ),
    (
      'little while the salary is not there',
      _january(now: (640000, 640000), arrived: false),
      'Baru sebanyak ini yang longgar. Rencana penuhnya menunggu gaji $_month.',
      'Catat gaji',
    ),
    (
      'the wallet without a bill',
      _january(
        rows: [('savings', 'buffer', 'first_step', null, 1200000, 6500000)],
      ),
      'Sisihkan ke dompet cadangan. Kurang Rp6.500.000 untuk Rp10 juta pertama '
          'di tangga 1.',
      'Buat dompet cadangan',
    ),
    (
      'the first thing when more fits',
      _january(
        now: (1200000, 1200000),
        rows: [
          ('savings', 'debt', 'smallest_debt', 'p', 300000, 300000),
          ('savings', 'buffer', 'first_step', null, 900000, 6500000),
        ],
      ),
      'Lunasi Paylater Rp300.000 dulu. Uang harian Anda cukup, setelah '
          'disisihkan untuk kebutuhan bulan ini. Selebihnya mengikuti '
          'pembagian utang dan tabungan.',
      'Catat pembayaran Paylater',
    ),
  ]) {
    testWidgets('suggests to move $name', (tester) async {
      await _open(tester, _api(reply));
      expect(find.text(says), findsOneWidget);
      for (final label in [
        'Catat pembayaran Paylater',
        'Catat gaji',
        'Buat dompet cadangan',
      ]) {
        expect(
          find.text(label),
          label == button ? findsOneWidget : findsNothing,
          reason: label,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('says nothing about today in a period that is over', (
    tester,
  ) async {
    await _open(tester, _api(_january(period: ('2026-01-01', '2026-01-31'))));
    expect(find.text('Rencana Januari'), findsOneWidget);
    expect(find.text('Bisa dipindahkan sekarang'), findsNothing);
  });

  testWidgets('keeps the last answer without a connection', (tester) async {
    final device = MemoryDevice();
    await _open(tester, _api(_second), device: device);
    await tester.pumpWidget(const SizedBox());
    await _open(
      tester,
      FakeApi({
        'refresh': [offline],
      }),
      device: device,
    );
    expect(find.text('Rp2.024.000'), findsOneWidget);
  });

  testWidgets('a server without it does not break the sync', (tester) async {
    await _open(
      tester,
      _api(failure(404, 'not_found', 'Alamat tidak ditemukan.')),
    );
    expect(find.textContaining('belum tersedia dari server'), findsOneWidget);
    expect(find.textContaining('Tersinkron'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    final handle = tester.ensureSemantics();
    for (final (path, reply) in [
      ('/wawasan', _second),
      ('/wawasan/rencana-alokasi', _second),
      ('/wawasan/rencana-alokasi', _january()),
      ('/wawasan/rencana-alokasi', _january(arrived: false)),
    ]) {
      await _open(tester, _api(reply), path: path, textScale: 2);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.pumpWidget(const SizedBox());
    }
    handle.dispose();
  });
}
