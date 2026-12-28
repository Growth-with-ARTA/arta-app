import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:arta/app/router.dart';
import 'package:arta/core/api/streaming_adapter.dart';
import 'package:arta/features/chat/state/chat_view_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fakes.dart';

const _question = 'Berapa pengeluaran makan bulan ini?';

Map<String, Object?> _message(
  String id,
  String role,
  String content, {
  List<String> tools = const [],
  bool cut = false,
  List<Object> citations = const [],
  List<Object> drafts = const [],
}) => {
  'id': id,
  'role': role,
  'content': content,
  'tools': tools,
  'citations': citations,
  'drafts': drafts,
  'cut': cut,
  'created_at': '2026-12-24T03:00:00Z',
};

final _answer = _message(
  'a1',
  'assistant',
  'Rp18.000 untuk makan ☕.',
  tools: ['get_spending_by_category', 'get_spending_by_category'],
);

Reply _items(List<Object> items) => (200, {'items': items});

final _list = _items([
  {'id': 'c1', 'title': _question, 'updated_at': '2026-12-24T03:00:00Z'},
]);

/// An answer that the test hands over event by event.
class _Answer {
  final _bytes = StreamController<Uint8List>();
  Reply get reply => (200, _bytes.stream);

  void raw(List<int> bytes) => _bytes.add(Uint8List.fromList(bytes));
  void event(String name, Object data) =>
      raw(utf8.encode('event: $name\ndata: ${jsonEncode(data)}\n\n'));
  void done([Object? message]) {
    event('done', {'message': message ?? _answer});
    end();
  }

  void end() => unawaited(_bytes.close());
}

FakeApi _api(Map<String, List<Reply>> replies, {bool agreed = true}) {
  final (status, json) = page(
    accounts: [walletJson('a', 'BCA'), walletJson('g', 'GoPay')],
    categories: [
      categoryJson('m', 'Makan & Minum'),
      categoryJson('i', 'Gaji', type: 'income', bucket: null),
    ],
  );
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

Future<ProviderContainer> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/tanya',
  Size size = const Size(390, 900),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(artaWith(api, MemoryTokenStore('refresh-0', '1')));
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(Scaffold).first),
  );
  container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return container;
}

/// The progress ring never settles. Ending a stream early waits for the real
/// clock, which a widget test stops.
Future<void> _wait(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<void> _ask(WidgetTester tester, String question) async {
  await tester.enterText(find.byType(TextField), question);
  await tester.testTextInput.receiveAction(TextInputAction.send);
  await _wait(tester);
}

List<RequestOptions> _asked(FakeApi api) => [
  for (final request in api.to('messages'))
    if (request.method == 'POST') request,
];

void main() {
  testWidgets('asks, says what it reads, and shows the answer as it comes', (
    tester,
  ) async {
    final answer = _Answer();
    final api = _api({
      'conversations': [_items([]), _list],
      'POST messages': [answer.reply],
    });
    await _open(tester, api);
    expect(find.text('Percakapan'), findsNothing);
    await _ask(tester, '  $_question ');

    final sent = _asked(api).single;
    expect((sent.data as Map)['content'], _question);
    expect((sent.data as Map)['id'], hasLength(36));
    expect(sent.receiveTimeout, greaterThan(const Duration(seconds: 90)));
    expect(find.text('Menyusun jawaban'), findsOneWidget);
    expect(
      api.to('messages').length,
      1,
      reason: 'a new conversation has no history to ask for',
    );

    answer.event('token', {'text': 'Saya cek dulu.'});
    await _wait(tester);
    expect(find.text('Saya cek dulu.'), findsOneWidget);
    answer.event('tool', {'name': 'get_spending_by_category'});
    await _wait(tester);
    expect(find.text('Saya cek dulu.'), findsNothing);
    expect(find.text('Membaca pengeluaran per kategori'), findsOneWidget);

    // Cut in the middle of a letter.
    final bytes = utf8.encode('event: token\ndata: {"text":"Rp18.000 ☕"}\n\n');
    final middle = bytes.indexOf(0xE2) + 1;
    answer.raw(bytes.sublist(0, middle));
    await _wait(tester);
    answer.raw(bytes.sublist(middle));
    await _wait(tester);
    expect(find.text('Rp18.000 ☕'), findsOneWidget);

    answer.done();
    await _wait(tester);
    await tester.pumpAndSettle();
    expect(find.text('Rp18.000 untuk makan ☕.'), findsOneWidget);
    // What it is based on stays closed until somebody asks.
    expect(find.text('ARTA membaca pengeluaran per kategori'), findsNothing);
    await tester.tap(find.text('Sumber jawaban'));
    await tester.pumpAndSettle();
    expect(find.text('ARTA membaca pengeluaran per kategori'), findsOneWidget);
    expect(find.byTooltip('Kirim'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Percakapan'), findsOneWidget);
    expect(find.text(_question), findsOneWidget);
  });

  testWidgets('records a sentence only once the user has filled in the rest', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1400);
    final prepared = _message(
      'd1',
      'assistant',
      'Pakai dompet yang mana?',
      tools: ['draft_transaction'],
      drafts: [
        {
          'id': 't1',
          'type': 'expense',
          'amount': 18000,
          'account_id': null,
          'category_id': 'm',
          'occurred_on': '2026-12-20',
          'merchant': '',
          'note': 'kopi',
        },
      ],
    );
    final answer = _Answer();
    final api = _api({
      'POST messages': [answer.reply],
      'transactions': [offline],
    });
    await _open(tester, api, size: const Size(390, 1400));
    await _ask(tester, 'kopi 18rb');
    expect((_asked(api).single.data as Map)['drafts'], isTrue);
    answer.event('tool', {'name': 'draft_transaction'});
    await _wait(tester);
    expect(find.text('Menyiapkan draf'), findsOneWidget);
    answer.done(prepared);
    await _wait(tester);
    await tester.pumpAndSettle();
    expect(find.text('Draf, belum tersimpan'), findsOneWidget);
    expect(find.text('Rp18.000'), findsOneWidget);
    expect(find.text('Belum diisi'), findsOneWidget);
    expect(find.text('Sumber jawaban'), findsNothing);

    Future<void> tap(String text) async {
      final target = find.text(text).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    // Corrected, the older card is about the same transaction.
    final corrected = _Answer();
    api.replies['POST messages'] = [corrected.reply];
    await _ask(tester, 'eh, 18rb itu kopi susu');
    corrected.done({
      ...prepared,
      'id': 'd2',
      'drafts': [
        {...(prepared['drafts']! as List).single as Map, 'note': 'kopi susu'},
      ],
    });
    await _wait(tester);
    await tester.pumpAndSettle();
    expect(find.text('Draf, belum tersimpan'), findsOneWidget);
    expect(find.text('Draf ini diganti yang di bawah.'), findsOneWidget);

    await tap('Periksa dan simpan');
    await tap('Simpan');
    expect(find.text('Pilih dompetnya.'), findsOneWidget);
    expect(api.to('transactions'), isEmpty);

    await tap('GoPay');
    await tap('Simpan');
    final sent = api.to('transactions').first.data as Map;
    expect(sent['id'], 't1', reason: 'so a draft is recorded only once');
    expect(
      [
        for (final k in ['account_id', 'category_id', 'amount', 'note'])
          sent[k],
      ],
      ['g', 'm', 18000, 'kopi susu'],
    );
    expect(DateTime.parse(sent['occurred_at'] as String).toLocal().day, 20);
    expect(find.text('Tersimpan di Transaksi'), findsOneWidget);
    expect(find.text('Periksa dan simpan'), findsNothing);

    // Undone it is a draft again, and then the same row comes back.
    await tap('Urungkan');
    expect(find.text('Draf, belum tersimpan'), findsOneWidget);
    await tap('Periksa dan simpan');
    expect(find.text('Pemasukan'), findsNothing);
    await tap('GoPay');
    await tap('Simpan');
    expect(find.text('Tersimpan di Transaksi'), findsOneWidget);
    await tap('Buka transaksi');
    expect(find.text('−Rp18.000'), findsWidgets);
    // The time limit of dio for the first answer, which has arrived already.
    await tester.pump(const Duration(seconds: 101));
  });

  testWidgets('saves several drafts with one tap, and undoes them', (
    tester,
  ) async {
    Map<String, Object?> draft(String id, Map<String, Object?> more) => {
      'id': id,
      'type': 'expense',
      'amount': 18000,
      'fee': 0,
      'account_id': 'g',
      'to_account_id': null,
      'category_id': 'm',
      'occurred_on': '2026-12-24',
      'merchant': '',
      'note': '',
      'suggested': <String>[],
      ...more,
    };
    final api = _api({
      'GET messages': [
        _items([
          _message('q1', 'user', 'kopi 18rb, isi gopay 50rb, parkir'),
          _message(
            'a1',
            'assistant',
            'Periksa ketiganya.',
            drafts: [
              draft('t1', {
                'note': 'kopi',
                'suggested': ['account'],
              }),
              draft('t2', {
                'type': 'transfer',
                'amount': 50000,
                'fee': 1500,
                'account_id': 'a',
                'to_account_id': 'g',
                'category_id': null,
              }),
              draft('t3', {'amount': null, 'note': 'parkir'}),
            ],
          ),
        ]),
      ],
      'transactions': [offline],
    });
    await _open(tester, api, path: '/tanya/c1', size: const Size(390, 2400));
    await tester.pumpAndSettle();
    expect(find.text('GoPay (biasanya)'), findsOneWidget);
    expect(find.text('Rp1.500'), findsOneWidget);
    expect(find.text('Periksa dan simpan'), findsOneWidget);
    expect(find.text('Simpan'), findsNWidgets(2));

    await tester.tap(find.text('Simpan 2 yang lengkap'));
    await tester.pumpAndSettle();
    expect(find.text('Tersimpan di Transaksi'), findsNWidgets(2));
    expect(find.text('Draf, belum tersimpan'), findsOneWidget);
    final sent = api.to('transactions').first.data as Map;
    expect(
      [sent['id'], sent['account_id'], sent['amount']],
      ['t1', 'g', 18000],
    );

    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(find.text('Tersimpan di Transaksi'), findsNothing);
    // One by one works as well.
    await tester.tap(find.text('Simpan').first);
    await tester.pumpAndSettle();
    expect(find.text('Tersimpan di Transaksi'), findsOneWidget);

    // The form starts with all of a transfer.
    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Rp51.500, masuk ke GoPay Rp50.000'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 101));
  });

  testWidgets('shows where an answer comes from, and opens it', (tester) async {
    Object source(int n, String kind, String id, String title, String text) => {
      'n': n,
      'kind': kind,
      'source_id': id,
      'title': title,
      'text': text,
    };
    final api = _api({
      'GET messages': [
        _items([
          _message('q1', 'user', _question),
          _message(
            'a1',
            'assistant',
            'Dana darurat untuk hal tak terduga [1]. Ada kopi [2]. Tablet [3].',
            tools: ['search_knowledge', 'search_my_notes', 'search_web'],
            citations: [
              source(
                1,
                'knowledge',
                'dana-darurat#Apa itu',
                'Materi: Dana darurat › Apa itu dana darurat',
                'Uang untuk hal tidak terduga.',
              ),
              source(2, 'note', 't1', 'Catatan 23 Des 2026', 'Kedai Kopi'),
              source(
                3,
                'web',
                'https://toko.example/tablet',
                'Tablet Contoh, toko.example',
                'Rp4.300.000 garansi resmi',
              ),
            ],
          ),
        ]),
      ],
    });
    final container = await _open(
      tester,
      api,
      path: '/tanya/c1',
      size: const Size(360, 800),
      textScale: 2,
    );
    expect(find.text('Catatan 23 Des 2026'), findsNothing);
    await tester.ensureVisible(find.text('Sumber jawaban'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sumber jawaban'));
    await tester.pumpAndSettle();
    expect(
      find.text('ARTA membaca materi ARTA, catatan Anda, internet'),
      findsOne,
    );

    await tester.ensureVisible(
      find.text('Dana darurat › Apa itu dana darurat'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dana darurat › Apa itu dana darurat'));
    await tester.pumpAndSettle();
    expect(find.text('Uang untuk hal tidak terduga.'), findsOne);
    expect(find.text('Buka transaksi'), findsNothing);
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tablet Contoh, toko.example'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tablet Contoh, toko.example'));
    await tester.pumpAndSettle();
    expect(find.text('Buka halaman'), findsOne);
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Catatan 23 Des 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Catatan 23 Des 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka transaksi'));
    await tester.pumpAndSettle();
    expect(container.read(routerProvider).state.uri.path, '/transaksi/t1');
    expect(tester.takeException(), isNull);
  });

  testWidgets('gives a conversation another name', (tester) async {
    final api = _api({
      'GET conversations': [
        _list,
        _items([
          {
            'id': 'c1',
            'title': 'Makan Desember',
            'updated_at': '2026-12-24T03:00:00Z',
          },
        ]),
      ],
      'GET messages': [
        _items([_message('q1', 'user', _question), _answer]),
      ],
      'PATCH c1': [
        offline,
        (200, {'id': 'c1'}),
      ],
    });
    await _open(tester, api, path: '/tanya/c1');
    await tester.tap(find.byTooltip('Ganti nama percakapan'));
    await tester.pumpAndSettle();
    final name = find.widgetWithText(TextField, 'Nama percakapan');
    await tester.enterText(name, '  ');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Tulis nama percakapannya.'), findsOneWidget);
    await tester.enterText(name, ' Makan Desember ');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tidak bisa tersambung'), findsOneWidget);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(api.to('c1').last.data, {'title': 'Makan Desember'});
    expect(find.text('Makan Desember'), findsOneWidget);
    // The question itself stays what it was.
    expect(find.text(_question), findsOneWidget);
  });

  testWidgets('a wide screen keeps the conversations beside the open one', (
    tester,
  ) async {
    final api = _api({
      'GET conversations': [_list],
      'GET messages': [
        _items([_message('q1', 'user', _question), _answer]),
      ],
    });
    await _open(tester, api, size: const Size(1917, 950));
    expect(find.text('Percakapan baru'), findsOneWidget);
    await tester.tap(find.text(_question));
    await tester.pumpAndSettle();
    expect(find.text('Rp18.000 untuk makan ☕.'), findsOneWidget);
    expect(find.text('Percakapan baru'), findsOneWidget);
    // The question stands at the right edge of the screen.
    final bubble = tester.getRect(find.text(_question).last);
    expect(bubble.right, greaterThan(1850));
  });

  testWidgets('a new conversation joins the list beside it', (tester) async {
    final answer = _Answer();
    final api = _api({
      'conversations': [_items([]), _list],
      'POST messages': [answer.reply],
    });
    await _open(tester, api, size: const Size(1000, 900));
    expect(tester.takeException(), isNull);
    expect(find.text(_question), findsNothing);
    await _ask(tester, _question);
    answer.done();
    await tester.pumpAndSettle();
    await _wait(tester);
    expect(tester.takeException(), isNull);
    // The question itself, the title above it, and the row in the list.
    expect(find.text(_question), findsNWidgets(3));
  });

  testWidgets('asks again after renewing an expired session', (tester) async {
    final answer = _Answer();
    final api = _api({
      'refresh': [session(1), session(2)],
      'POST messages': [
        failure(401, 'invalid_session', 'Silakan masuk lagi.'),
        answer.reply,
      ],
    });
    await _open(tester, api);
    await _ask(tester, _question);
    answer.done();
    await _wait(tester);
    await tester.pumpAndSettle();
    expect(find.text('Rp18.000 untuk makan ☕.'), findsOneWidget);
    final sent = _asked(api);
    expect(sent, hasLength(2));
    expect((sent.first.data as Map)['id'], (sent.last.data as Map)['id']);
  });

  testWidgets('goes on answering behind another screen', (tester) async {
    final answer = _Answer();
    final api = _api({
      'POST messages': [answer.reply],
    });
    await _open(tester, api);
    await tester.tap(find.text('Apakah anggaran saya masih aman?'));
    await _wait(tester);
    final path = _asked(api).single.uri.pathSegments;
    final id = path[path.length - 2];
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    container.read(routerProvider).go('/');
    await _wait(tester);
    answer.event('token', {'text': 'Masih '});
    await _wait(tester);
    container.read(routerProvider).go('/tanya/$id');
    await _wait(tester);
    expect(find.text('Masih '), findsOneWidget);
    answer.done();
    await _wait(tester);
    await tester.pumpAndSettle();
    expect(find.text('Rp18.000 untuk makan ☕.'), findsOneWidget);
    expect(_asked(api), hasLength(1));
  });

  testWidgets('stops, fails, and tries again without asking twice', (
    tester,
  ) async {
    final stopped = _Answer(), broken = _Answer(), failed = _Answer();
    final api = _api({
      'GET messages': [
        _items([_message('q0', 'user', 'Halo'), _answer]),
      ],
      'POST messages': [
        stopped.reply,
        broken.reply,
        failed.reply,
        failure(429, 'quota_exceeded', 'Jatah hari ini habis.'),
        offline,
        (200, {'items': <Object>[]}),
      ],
    });
    await _open(tester, api, path: '/tanya/c1');
    expect(find.text('Rp18.000 untuk makan ☕.'), findsOneWidget);
    await _ask(tester, _question);
    stopped.event('token', {'text': 'Sebentar'});
    await _wait(tester);
    await tester.tap(find.byTooltip('Hentikan jawaban'));
    await tester.pumpAndSettle();
    expect(find.text('Jawabannya Anda hentikan.'), findsOneWidget);
    expect(find.text('Sebentar'), findsNothing);
    expect(_asked(api).single.cancelToken!.isCancelled, isTrue);

    Future<void> retry() async {
      await tester.tap(find.text('Coba lagi'));
      await _wait(tester);
    }

    await retry();
    broken.event('token', {'text': 'Rp'});
    broken.end();
    await _wait(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('Jawabannya terputus'), findsOneWidget);

    await retry();
    failed.event('error', {'code': 'ai_failed', 'message': 'AI gagal.'});
    failed.end();
    await _wait(tester);
    await tester.pumpAndSettle();
    expect(find.text('AI gagal.'), findsOneWidget);

    await retry();
    expect(find.text('Jatah hari ini habis.'), findsOneWidget);
    await retry();
    expect(find.textContaining('Tidak bisa tersambung'), findsOneWidget);
    await retry();
    expect(find.textContaining('Jawabannya terputus'), findsOneWidget);

    final sent = _asked(api);
    expect(sent, hasLength(6));
    expect({for (final one in sent) (one.data as Map)['id']}, hasLength(1));
    expect(find.text(_question), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without consent reads and deletes, but does not ask', (
    tester,
  ) async {
    final api = _api(agreed: false, {
      'GET conversations': [_list, _items([])],
      'GET messages': [
        _items([_message('q1', 'user', _question), _answer]),
      ],
      'DELETE c1': [offline, (204, null)],
    });
    await _open(tester, api);
    await tester.scrollUntilVisible(find.text(_question), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text(_question));
    await tester.pumpAndSettle();
    expect(find.text('Rp18.000 untuk makan ☕.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Setujui AI untuk bertanya lagi'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus percakapan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, hapus'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tidak bisa tersambung'), findsOneWidget);
    await tester.tap(find.text('Ya, hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Percakapan dihapus.'), findsOneWidget);
    expect(find.text('Hapus percakapan ini?'), findsNothing);
    expect(find.text('AI belum disetujui'), findsOneWidget);
    expect(find.text(_question), findsNothing);
    expect(_asked(api), isEmpty);
  });

  testWidgets('hears that consent was withdrawn on another device', (
    tester,
  ) async {
    final api = _api({
      'GET messages': [
        _items([_message('q1', 'user', _question)]),
      ],
      'POST messages': [
        failure(403, 'ai_consent_required', 'Setujui dulu pemakaian AI.'),
      ],
    });
    await _open(tester, api, path: '/tanya/c1');
    expect(find.text('Pertanyaan ini belum terjawab.'), findsOneWidget);
    final syncs = api.to('sync').length;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Setujui dulu pemakaian AI.'), findsOneWidget);
    expect((_asked(api).single.data as Map)['id'], 'q1');
    expect(api.to('sync').length, greaterThan(syncs));
  });

  testWidgets('says so when a conversation is gone or cannot be read', (
    tester,
  ) async {
    final api = _api({
      'GET messages': [
        offline,
        failure(404, 'not_found', 'Alamat tidak ditemukan.'),
      ],
    });
    await _open(tester, api, path: '/tanya/c1');
    expect(find.textContaining('Tidak bisa tersambung'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('sudah dihapus'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('leaving the account stops the answer', (tester) async {
    final answer = _Answer();
    final api = _api({
      'POST messages': [answer.reply],
      'logout': [(204, null)],
    });
    final container = await _open(tester, api);
    await _ask(tester, _question);
    final path = _asked(api).single.uri.pathSegments;
    expect(container.read(chatProvider(path[path.length - 2])).busy, isTrue);
    container.read(routerProvider).go('/akun');
    await _wait(tester);
    await tester.scrollUntilVisible(find.text('Keluar'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, keluar'));
    await tester.pumpAndSettle();
    expect(_asked(api).single.cancelToken!.isCancelled, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the field above the keyboard, also at 200% text', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final cut = _message('a2', 'assistant', 'Panjang. ' * 60, cut: true);
    for (final scale in [1.0, 2.0]) {
      for (final path in ['/tanya', '/tanya/c1']) {
        await tester.pumpWidget(const SizedBox());
        await _open(
          tester,
          _api({
            'conversations': [_list],
            'GET messages': [
              _items([
                _message('q1', 'user', _question),
                cut,
                _message('q2', 'user', _question),
              ]),
            ],
          }),
          path: path,
          size: const Size(360, 640),
          textScale: scale,
        );
        expect(tester.takeException(), isNull, reason: '$path at $scale');
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'keyboard at $scale');
      expect(tester.getBottomLeft(find.byType(TextField)).dy, lessThan(360));
      expect(tester.getTopLeft(find.byType(TextField)).dy, greaterThan(60));
      tester.view.resetViewInsets();
    }
    semantics.dispose();
  });

  test(
    'the adapter for browsers sends, streams, and reports failures',
    () async {
      late http.BaseRequest sent;
      late String body;
      var aborted = false;
      final cancel = CancelToken();
      final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
        ..httpClientAdapter = StreamingAdapter(
          MockClient.streaming((request, bytes) async {
            sent = request;
            body = await bytes.bytesToString();
            if (request.url.path == '/gone') throw http.ClientException('gone');
            if (request.url.path == '/slow') {
              await (request as http.Abortable).abortTrigger;
              aborted = true;
              throw http.RequestAbortedException();
            }
            return http.StreamedResponse(
              Stream.fromIterable([
                [1, 2],
                [3],
              ]).asyncMap((part) {
                if (request.url.path == '/broken' && part.length == 1) {
                  throw http.ClientException('broken');
                }
                return part;
              }),
              200,
              headers: {'content-type': 'text/event-stream'},
            );
          }),
        );
      Future<List<List<int>>> ask(String path) async =>
          (await dio.post<ResponseBody>(
            path,
            data: {'content': 'Halo ☕'},
            cancelToken: cancel,
            options: Options(
              responseType: ResponseType.stream,
              headers: {'Authorization': 'Bearer 1'},
            ),
          )).data!.stream.toList();

      expect(await ask('/ask'), [
        [1, 2],
        [3],
      ]);
      expect(sent.method, 'POST');
      expect(sent.headers['Authorization'], 'Bearer 1');
      expect(sent.headers['content-type'], startsWith('application/json'));
      expect(jsonDecode(body), {'content': 'Halo ☕'});
      final offlineError = throwsA(
        isA<DioException>().having(
          (error) => error.type,
          'type',
          DioExceptionType.connectionError,
        ),
      );
      await expectLater(ask('/gone'), offlineError);
      await expectLater(ask('/broken'), offlineError);

      final slow = expectLater(
        ask('/slow'),
        throwsA(
          isA<DioException>().having(CancelToken.isCancel, 'cancel', true),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      cancel.cancel();
      await slow;
      await Future<void>.delayed(Duration.zero);
      expect(aborted, isTrue);
    },
  );
}
