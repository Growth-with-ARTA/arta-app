import 'package:arta/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _finding = 'Makan & Minum naik Rp500.000 menjadi Rp1.500.000.';

Map<String, Object?> _insight({
  bool outdated = false,
  String text = _finding,
}) => {
  'id': 'i1',
  'period': {'start': '2026-11-01', 'end': '2026-11-30'},
  'outdated': outdated,
  'created_at': '2026-12-02T03:00:00Z',
  'findings': [
    {
      'text': text,
      'name': 'Makan & Minum',
      'figure': 'kebutuhan, Rp1.500.000, 30% dari pemasukan',
    },
  ],
  'interpretation': 'Makan naik selagi pemasukan tetap.',
  'suggestions': ['Coba tetapkan anggaran makan.'],
  'limits': ['Hanya membaca yang tercatat di ARTA, tanpa tahu alasannya.'],
};

Reply _list([Map<String, Object?>? november]) => (
  200,
  {
    'items': [
      {
        'period': {'start': '2026-11-01', 'end': '2026-11-30'},
        'insight': november,
      },
      {
        'period': {'start': '2026-10-01', 'end': '2026-10-31'},
        'insight': null,
      },
    ],
  },
);

FakeApi _api(Map<String, List<Reply>> replies, {bool agreed = true}) {
  final (status, json) = page(accounts: [walletJson('a', 'BCA')]);
  return FakeApi({
    'refresh': [session(1)],
    'sync': [
      (
        status,
        {
          ...json! as Map<String, Object?>,
          'me': {...profile(), 'ai_enabled': agreed},
        },
      ),
    ],
    ...replies,
  });
}

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/wawasan/insight/month_2026-11-01_2026-11-30',
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 2400);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(artaWith(api, MemoryTokenStore('refresh-0', '1')));
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider)
      .go(path);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('from Wawasan to a period, and has its insight written', (
    tester,
  ) async {
    final api = _api({
      'GET insights': [_list()],
      'POST insights': [(201, _insight())],
    });
    await _open(tester, api, path: '/wawasan');
    expect(find.text('Segera hadir'), findsNothing);
    await tester.tap(find.text('Insight'));
    await tester.pumpAndSettle();
    // An older one without an insight is out of the way, but can be asked for.
    expect(find.text('Belum ada insight'), findsOneWidget);
    await tester.tap(find.text('Yang terlewat'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada insight'), findsNWidgets(2));
    await tester.tap(find.text('1 Nov 2026 – 30 Nov 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat insight'));
    await tester.pumpAndSettle();

    final sent = api.to('insights').last;
    expect(sent.data, {'kind': 'month', 'period_start': '2026-11-01'});
    expect(sent.receiveTimeout, greaterThan(const Duration(seconds: 90)));
    expect(find.text(_finding), findsOneWidget);
    expect(find.textContaining('30% dari pemasukan'), findsNothing);
    await tester.tap(find.text('Data dan batasan'));
    await tester.pumpAndSettle();
    for (final line in [
      _finding,
      'Makan & Minum, kebutuhan, Rp1.500.000, 30% dari pemasukan',
      'Makan naik selagi pemasukan tetap.',
      'Coba tetapkan anggaran makan.',
      'Hanya membaca yang tercatat di ARTA, tanpa tahu alasannya.',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(find.text('Buat insight'), findsNothing);

    // The list knows it too.
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text(_finding), findsOneWidget);
    expect(find.text('Belum ada insight'), findsOneWidget);
  });

  testWidgets('an outdated one says so, and a refusal says why', (
    tester,
  ) async {
    const spent = 'Jatah insight Anda hari ini sudah habis. Coba lagi besok.';
    final api = _api({
      'GET insights': [_list(_insight(outdated: true))],
      'POST insights': [
        failure(429, 'quota_exceeded', spent),
        (201, _insight(text: 'Makan & Minum naik.')),
      ],
    });
    await _open(tester, api);
    expect(find.textContaining('sudah berubah'), findsOneWidget);
    expect(find.text(_finding), findsOneWidget);
    await tester.tap(find.text('Buat ulang insight'));
    await tester.pumpAndSettle();
    expect(find.text(spent), findsOneWidget);
    expect(find.text(_finding), findsOneWidget);
    await tester.tap(find.text('Buat ulang insight'));
    await tester.pumpAndSettle();
    expect(find.text('Makan & Minum naik.'), findsOneWidget);
    expect(find.textContaining('sudah berubah'), findsNothing);
  });

  testWidgets('without consent an insight can be read but not written', (
    tester,
  ) async {
    final api = _api({
      'GET insights': [_list(_insight(outdated: true))],
    }, agreed: false);
    await _open(tester, api);
    expect(find.text(_finding), findsOneWidget);
    expect(find.text('Buat ulang insight'), findsNothing);
    await tester.tap(find.text('Lihat persetujuan AI'));
    await tester.pumpAndSettle();
    expect(find.text('Setujui pemakaian AI'), findsOneWidget);
    expect(find.textContaining('ditulis menjadi insight'), findsOneWidget);
  });

  testWidgets('offline, empty, and an unknown period', (tester) async {
    final api = _api({
      'GET insights': [
        offline,
        (200, {'items': <Object>[]}),
      ],
    });
    await _open(tester, api, path: '/wawasan/insight');
    expect(find.textContaining('Tidak bisa tersambung'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Belum ada bulan'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    await _open(
      tester,
      _api({
        'GET insights': [_list()],
      }),
      path: '/wawasan/insight/kemarin',
    );
    expect(find.textContaining('Tidak ada catatan'), findsOneWidget);
  });

  testWidgets('each kind has its own list', (tester) async {
    final api = _api({
      'insights?kind=month': [_list()],
      'insights?kind=week': [
        (
          200,
          {
            'items': [
              {
                'period': {'start': '2026-11-02', 'end': '2026-11-08'},
                'insight': _insight(text: 'Minggu ini tenang.'),
              },
            ],
          },
        ),
      ],
    });
    await _open(tester, api, path: '/wawasan/insight');
    await tester.tap(find.text('Minggu'));
    await tester.pumpAndSettle();
    expect(find.text('1 Nov 2026 – 30 Nov 2026'), findsNothing);
    await tester.tap(find.text('2 Nov 2026 – 8 Nov 2026'));
    await tester.pumpAndSettle();
    expect(find.text('Minggu ini tenang.'), findsOneWidget);
  });

  testWidgets('chosen days get an insight, which joins the list', (
    tester,
  ) async {
    final api = _api({
      'POST insights': [
        (
          422,
          {
            'error': {
              'code': 'invalid_fields',
              'message': 'Periksa lagi isiannya.',
              'fields': {'period_start': 'Belum ada catatan di rentang ini.'},
            },
          },
        ),
        (201, _insight()),
      ],
    });
    await _open(tester, api, path: '/wawasan/insight');
    await tester.tap(find.text('Pilihan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih rentang tanggal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih tanggal awal dan akhir.'), findsOneWidget);
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();

    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider)
        .go('/wawasan/insight/custom_2026-11-05_2026-11-12');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat insight'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada catatan di rentang ini.'), findsOneWidget);
    await tester.tap(find.text('Buat insight'));
    await tester.pumpAndSettle();
    expect(api.to('insights').last.data, {
      'kind': 'custom',
      'period_start': '2026-11-05',
      'period_end': '2026-11-12',
    });
    expect(find.text(_finding), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('5 Nov 2026 – 12 Nov 2026'), findsOneWidget);
  });

  testWidgets('list and detail share the smallest wide screen', (tester) async {
    final api = _api({
      'insights?kind=month': [_list(_insight())],
      'insights?kind=week': [
        (200, {'items': <Object>[]}),
      ],
    });
    await _open(tester, api, path: '/wawasan/insight');
    tester.view.physicalSize = const Size(1000, 900);
    await tester.pumpAndSettle();
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider)
        .go('/wawasan/insight/month_2026-11-01_2026-11-30');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(ListView).last).width, greaterThan(420));
    // Another kind does not leave this one open beside its list.
    await tester.tap(find.text('Minggu'));
    await tester.pumpAndSettle();
    expect(find.text('Penafsiran'), findsNothing);
    expect(find.text('Pilih insight'), findsOneWidget);
  });

  testWidgets('fits a narrow phone with large text', (tester) async {
    for (final path in [
      '/wawasan/insight',
      '/wawasan/insight/month_2026-11-01_2026-11-30',
    ]) {
      await _open(
        tester,
        _api({
          'GET insights': [_list(_insight(outdated: true))],
        }),
        path: path,
        textScale: 2,
      );
      expect(tester.takeException(), isNull, reason: path);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
