import 'package:arta/app/router.dart';
import 'package:arta/shared/display.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// On the third step, with every other state further on.
final _third = ladderReply(
  current: 3,
  steps: {
    1: (true, true, (14500000, 10000000, 145)),
    3: (true, false, (4500000, 12000000, 37)),
    4: (true, true, (3000000, 2400000, 125)),
    6: (true, false, (90000000, 0, null)),
  },
  multiplier: 4,
  average: 3000000,
  periods: 2,
);

FakeApi _api(
  Reply ladder, {
  List<Map<String, Object?>> accounts = const [],
  List<Map<String, Object?>> goals = const [],
}) => FakeApi({
  'refresh': [session(1)],
  'sync': [
    page(accounts: [walletJson('a', 'BCA'), ...accounts], goals: goals),
  ],
  'ladder': [ladder],
});

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/wawasan/7-tangga',
  MemoryDevice? device,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 3600);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    artaWith(api, MemoryTokenStore('refresh-0', '1'), device),
  );
  await tester.pumpAndSettle();
  _go(tester, path);
  await tester.pumpAndSettle();
}

void _go(WidgetTester tester, String path) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider)
        .go(path);

String _path(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider)
        .state
        .uri
        .path;

void main() {
  testWidgets('opens from Wawasan and shows the step, its terms and progress', (
    tester,
  ) async {
    await _open(tester, _api(_third), path: '/wawasan');
    await tester.tap(find.text('Tangga 3, Dana darurat 3 sampai 6 kali'));
    await tester.pumpAndSettle();

    expect(find.text('3 dari 7'), findsOneWidget);
    expect(find.text('Rp4.500.000 dari Rp12.000.000 · 37%'), findsOneWidget);
    expect(tester.widget<ShareBar>(find.byType(ShareBar)).percent, 37);
    expect(find.textContaining('minimal 4 kali rata-rata'), findsOneWidget);
    expect(find.textContaining('baru 2 dari 3 periode'), findsOneWidget);

    // Each state in words, and a later step that is met does not move it.
    for (final line in [
      'Sudah terpenuhi · Rp14.500.000 dari Rp10.000.000\n',
      'Tangga saat ini · Rp4.500.000',
      'Sudah terpenuhi · Rp3.000.000 dari Rp2.400.000\n',
      'Belum bisa dinilai\n',
      'Belum terpenuhi · Sisa Rp90.000.000\n',
      'Terus berjalan\n',
    ]) {
      expect(find.textContaining(line), findsOneWidget, reason: line);
    }
    // Nothing is left of the debts, so there is no amount.
    expect(
      find.textContaining('Sudah terpenuhi\nSyaratnya semua utang'),
      findsOneWidget,
    );
    expect(find.textContaining('tidak berafiliasi'), findsOneWidget);
    expect(find.textContaining('interpretasi ARTA'), findsOneWidget);
    expect(find.textContaining('agal'), findsNothing);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(_path(tester), '/wawasan');
  });

  testWidgets('says why a step does not apply', (tester) async {
    await _open(tester, _api(ladderReply(steps: {5: (false, null, null)})));
    expect(
      find.text('Tidak berlaku\nAnda tidak punya dompet KPR.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Tidak berlaku\nAnda tidak punya dan belum berencana punya anak.',
      ),
      findsOneWidget,
    );
  });

  // What the button of the current step is, and what it opens.
  final buffer = walletJson('b', 'Cadangan', role: 'buffer');
  final fund = walletJson('d', 'Darurat', role: 'emergency');
  const open = (true, false, null);
  const unknown = (true, null, null);
  for (final (name, step, state, accounts, button, opens) in [
    (
      'no reserve',
      1,
      open,
      <Map<String, Object?>>[],
      'Buat dompet cadangan',
      'Nama',
    ),
    ('a reserve', 1, open, [buffer], 'Buka Dompet', '/dompet'),
    ('a debt', 2, open, [buffer], 'Buka Dompet', '/dompet'),
    (
      'no target yet',
      3,
      unknown,
      [buffer],
      'Isi biaya hidup',
      'Biaya hidup sebulan',
    ),
    ('no fund', 3, open, [buffer], 'Buat dompet dana darurat', 'Nama'),
    ('a fund', 3, open, [fund], 'Buka Dompet', '/dompet'),
    ('too few periods', 4, unknown, [fund], 'Catat transaksi', 'Nominal'),
    ('no investment', 4, open, [fund], 'Buat dompet investasi', 'Nama'),
    ('family unknown', 5, unknown, [fund], 'Isi di dana darurat', 'Anak'),
    ('children', 5, open, [fund], 'Buka Rencana', '/rencana'),
    ('a mortgage', 6, open, [fund], 'Buka Dompet', '/dompet'),
  ]) {
    testWidgets('leads on from step $step: $name', (tester) async {
      await _open(
        tester,
        _api(
          ladderReply(current: step, steps: {step: state}),
          accounts: accounts,
        ),
      );
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      if (opens.startsWith('/')) {
        expect(_path(tester), opens);
      } else {
        expect(find.text(opens), findsWidgets);
      }
    });
  }

  testWidgets('asks about the family in the fund that is there', (
    tester,
  ) async {
    await _open(
      tester,
      _api(
        ladderReply(current: 5),
        goals: [goalJson('d', 'Dana darurat', kind: 'emergency', target: null)],
      ),
    );
    await tester.tap(find.text('Isi di dana darurat'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah dana darurat'), findsOneWidget);
  });

  testWidgets('the last step has no button', (tester) async {
    await _open(tester, _api(ladderReply(current: 7)));
    expect(find.text('7 dari 7'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('keeps the last answer without a connection', (tester) async {
    final device = MemoryDevice();
    await _open(tester, _api(_third), device: device);
    await tester.pumpWidget(const SizedBox());
    await _open(
      tester,
      FakeApi({
        'refresh': [offline],
      }),
      device: device,
    );
    expect(find.text('3 dari 7'), findsOneWidget);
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
    for (final path in ['/wawasan', '/wawasan/7-tangga']) {
      await _open(tester, _api(_third), path: path, textScale: 2);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.pumpWidget(const SizedBox());
    }
    handle.dispose();
  });
}
