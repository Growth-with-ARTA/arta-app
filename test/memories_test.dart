import 'package:arta/app/router.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _fact = 'Gaji akhir bulan Anda pakai untuk bulan berikutnya.';

Map<String, Object?> _memory(String id, String content) => {
  'id': id,
  'content': content,
  'updated_at': '2026-12-24T03:00:00Z',
};

Reply _items(List<Object> items) => (200, {'items': items});

/// An answer from before, with what it proposed.
final _answered = _items([
  {
    'id': 'a1',
    'role': 'assistant',
    'content': 'Usulannya ada di bawah.',
    'tools': ['propose_memory', 'calculate_money_left'],
    'citations': <Object>[],
    'drafts': <Object>[],
    'memories': [
      {'id': 'm1', 'kind': 'fact', 'content': _fact, 'amount': null},
      {
        'id': 'm2',
        'kind': 'living_cost',
        'content': 'Biaya hidup sebulan',
        'amount': 720000,
      },
    ],
    'cut': false,
    'created_at': '2026-12-24T03:00:00Z',
  },
]);

/// What the server says of the account, with [cost] as its living costs.
Reply _account({bool agreed = true, int cost = 500000}) {
  final (status, json) = page(accounts: [walletJson('a', 'BCA')]);
  return (
    status,
    {
      ...json! as Map<String, Object?>,
      'me': {...profile(), 'ai_enabled': agreed, 'living_cost': cost},
    },
  );
}

Future<FakeApi> _open(
  WidgetTester tester,
  Map<String, List<Reply>> replies, {
  required String path,
  bool agreed = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 1400);
  addTearDown(tester.view.reset);
  final api = FakeApi({
    'refresh': [session(1)],
    'sync': [_account(agreed: agreed)],
    ...replies,
  });
  await tester.pumpWidget(artaWith(api, MemoryTokenStore('refresh-0', '1')));
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider)
      .go(path);
  await tester.pumpAndSettle();
  return api;
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

List<RequestOptions> _sent(FakeApi api, String method, String name) => [
  for (final request in api.to(name))
    if (request.method == method) request,
];

void main() {
  testWidgets('a proposal counts only once the user saves it', (tester) async {
    final api = await _open(tester, {
      'messages': [_answered],
      'GET memories': [
        _items([]),
        _items([_memory('m1', _fact)]),
      ],
      'POST memories': [offline, (201, _memory('m1', _fact))],
      'me': [
        (200, {...profile(), 'ai_enabled': true, 'living_cost': 720000}),
      ],
    }, path: '/tanya/c1');
    expect(
      find.text('Usulan untuk diingat, belum tersimpan'),
      findsNWidgets(2),
    );
    // What it would replace.
    expect(find.text('Rp720.000'), findsOneWidget);
    expect(find.text('Rp500.000'), findsOneWidget);
    expect(_sent(api, 'POST', 'memories'), isEmpty);

    // It did not get there, so it does not say so.
    await _tap(tester, find.text('Simpan').first);
    expect(
      find.text('Usulan untuk diingat, belum tersimpan'),
      findsNWidgets(2),
    );
    await _tap(tester, find.text('Simpan').first);
    expect(
      [for (final r in _sent(api, 'POST', 'memories')) r.data],
      List.filled(2, {'id': 'm1', 'content': _fact}),
      reason: 'the same id keeps it from being stored twice',
    );
    expect(find.text('Diingat ARTA'), findsOneWidget);

    api.replies['sync'] = [_account(cost: 720000)];
    await _tap(tester, find.text('Simpan'));
    expect(api.to('me').single.data, {'living_cost': 720000});
    expect(find.text('Diingat ARTA'), findsNWidgets(2));
    expect(find.text('Simpan'), findsNothing);

    await _tap(tester, find.text('Sumber jawaban'));
    expect(find.text('ARTA membaca hitungan sisa uang'), findsOneWidget);
    await _tap(tester, find.text('Lihat yang diingat').first);
    expect(find.text('Yang ARTA tahu tentang Anda'), findsOneWidget);
    expect(find.text('Rp720.000'), findsOneWidget);
  });

  testWidgets('writes, changes and forgets, and keeps what did not save', (
    tester,
  ) async {
    final api = await _open(tester, {
      'GET memories': [
        offline,
        _items([]),
        _items([_memory('m1', _fact)]),
        _items([_memory('m1', 'Saya ngekos.')]),
        _items([]),
      ],
      'POST memories': [
        (
          422,
          {
            'error': {
              'code': 'validation',
              'message': 'Periksa lagi isian Anda.',
              'fields': {'content': 'Jangan menyimpan nomor kartu di sini.'},
            },
          },
        ),
        (201, _memory('m1', _fact)),
      ],
      'PATCH m1': [(200, _memory('m1', 'Saya ngekos.'))],
      'DELETE m1': [(204, null)],
    }, path: '/akun/ai');
    await _tap(tester, find.text('Yang ARTA tahu tentang Anda'));
    await _tap(tester, find.text('Coba lagi'));
    expect(find.textContaining('Belum ada yang diingat'), findsOneWidget);
    expect(find.text('Rp500.000'), findsOneWidget);

    await _tap(tester, find.text('Tambah'));
    await _tap(tester, find.text('Simpan'));
    expect(find.text('Tulis dulu yang perlu diingat.'), findsOneWidget);
    expect(_sent(api, 'POST', 'memories'), isEmpty);
    await tester.enterText(find.byType(TextField), ' $_fact ');
    await _tap(tester, find.text('Simpan'));
    expect(find.text('Jangan menyimpan nomor kartu di sini.'), findsOneWidget);
    await _tap(tester, find.text('Simpan'));
    final sent = [
      for (final r in _sent(api, 'POST', 'memories')) r.data as Map,
    ];
    expect(sent.last['content'], _fact);
    expect(sent.first['id'], sent.last['id']);
    expect(find.byType(TextField), findsNothing);

    await _tap(tester, find.text(_fact));
    await tester.enterText(find.byType(TextField), 'Saya ngekos.');
    await _tap(tester, find.text('Simpan'));
    expect(_sent(api, 'PATCH', 'm1').single.data, {'content': 'Saya ngekos.'});

    await _tap(tester, find.text('Saya ngekos.'));
    await _tap(tester, find.text('Lupakan'));
    expect(_sent(api, 'DELETE', 'm1'), isEmpty);
    await _tap(tester, find.text('Ya, lupakan'));
    expect(_sent(api, 'DELETE', 'm1'), hasLength(1));
    expect(find.textContaining('Belum ada yang diingat'), findsOneWidget);
  });

  testWidgets('without consent it says that nothing goes out', (tester) async {
    await _open(
      tester,
      {
        'memories': [
          _items([_memory('m1', _fact)]),
        ],
      },
      path: '/akun/ingatan',
      agreed: false,
    );
    expect(find.textContaining('tidak dikirim ke mana pun'), findsOneWidget);
    expect(find.text(_fact), findsOneWidget);
  });
}
