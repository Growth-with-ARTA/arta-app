import 'package:arta/app/router.dart';
import 'package:arta/features/profile/data/profile_repository.dart';
import 'package:arta/features/profile/ui/living_cost.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

FakeApi _api({
  List<Reply>? health,
  Map<String, Object?>? market,
  Map<String, Object?> me = const {},
}) {
  final (status, sync) = page(accounts: [walletJson('a', 'BCA')]);
  return FakeApi({
    'refresh': [session(1)],
    'sync': [
      (
        status,
        {
          ...sync! as Map<String, Object?>,
          'me': {...profile(), ...me},
        },
      ),
    ],
    'overview': [overviewReply(market: market)],
    'health': ?health,
    'PATCH me': [
      (200, {...profile(), 'gender': 'male'}),
    ],
  });
}

Future<void> _open(
  WidgetTester tester,
  FakeApi api,
  String path, {
  MemoryDevice? device,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 2400);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    artaWith(api, MemoryTokenStore('refresh-0', '1'), device),
  );
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider)
      .go(path);
  await tester.pumpAndSettle();
}

final _known = healthReply(
  surplus: (5200000, 1496500, 71),
  emergency: (1500000, 2100000, 0.7),
  periods: 2,
  obligations: (850000, 5200000, 16),
  completeness: (20000, 0, 98),
);

void main() {
  test('greets by the first name only', () {
    expect(greet('Budi Santoso', Gender.male), 'Halo, Mas Budi');
    expect(greet('  Ada   Lestari ', Gender.female), 'Halo, Mba Ada');
    expect(greet('Dr. Ada Lestari', Gender.female), 'Halo, Mba Ada');
    expect(greet('M. Budi'), 'Halo, Budi');
    expect(greet('B.'), 'Halo, B.');
  });

  testWidgets('shows four indicators and what they are based on', (
    tester,
  ) async {
    await _open(tester, _api(health: [_known]), '/wawasan');
    expect(find.text('Rp3.703.500 · 71%'), findsOneWidget);
    expect(find.text('0,7 bulan'), findsOneWidget);
    expect(find.text('16% pemasukan'), findsOneWidget);
    expect(find.text('98% tercatat'), findsOneWidget);
    expect(find.textContaining('baru 2 dari 3 periode'), findsNWidgets(2));
    expect(find.textContaining('bukan nasihat keuangan'), findsOneWidget);
  });

  testWidgets('says what is missing instead, and where to go', (tester) async {
    await _open(
      tester,
      _api(health: [healthReply(completeness: (0, 1, null))]),
      '/wawasan',
    );
    expect(find.text('Belum ada catatan'), findsOneWidget);
    expect(find.text('Belum bisa dihitung'), findsOneWidget);
    expect(find.text('Cocokkan saldo dulu'), findsOneWidget);
    expect(find.textContaining('Isi biaya hidup sebulan dulu'), findsOneWidget);
    await tester.tap(find.text('Isi biaya hidup'));
    await tester.pumpAndSettle();
    expect(find.text('Berapa biaya hidup Anda sebulan?'), findsOneWidget);
    Navigator.of(tester.element(find.byType(LivingCostForm))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka Rencana'));
    await tester.pumpAndSettle();
    expect(find.text('Rencana'), findsOneWidget);
  });

  testWidgets('keeps the last indicators without a connection', (tester) async {
    final device = MemoryDevice();
    await _open(tester, _api(health: [_known]), '/wawasan', device: device);
    await tester.pumpWidget(const SizedBox());
    await _open(
      tester,
      FakeApi({
        'refresh': [offline],
      }),
      '/wawasan',
      device: device,
    );
    expect(find.text('0,7 bulan'), findsOneWidget);
  });

  testWidgets('a server without indicators does not break the sync', (
    tester,
  ) async {
    await _open(
      tester,
      _api(health: [failure(404, 'not_found', 'Alamat tidak ditemukan.')]),
      '/wawasan',
    );
    expect(find.textContaining('belum tersedia dari server'), findsOneWidget);
    expect(find.textContaining('Tersinkron'), findsOneWidget);
  });

  testWidgets('shows prices with their date, or nothing', (tester) async {
    await _open(
      tester,
      _api(
        market: {
          'date': '2026-12-24',
          'usd': 18433,
          'gold_gram': 2161856,
          'btc': 873595869,
        },
      ),
      '/',
    );
    expect(find.text('per 24 Des 2026'), findsOneWidget);
    expect(find.text('Rp18.433'), findsOneWidget);
    expect(find.text('Rp2.161.856'), findsOneWidget);
    expect(find.text('Rp873.595.869'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _open(tester, _api(), '/');
    expect(find.text('Harga pasar'), findsNothing);
  });

  testWidgets('takes who someone is, and shows it', (tester) async {
    final api = _api(
      me: {
        'display_name': 'Budi Santoso',
        'gender': 'female',
        'birth_place': 'Bandung',
        'birth_date': '1998-02-28',
        'age': 28,
      },
    );
    await _open(tester, api, '/');
    expect(find.text('Halo, Mba Budi'), findsOneWidget);
    await tester.tap(find.byTooltip('Akun'));
    await tester.pumpAndSettle();
    expect(find.text('28 tahun, lahir di Bandung'), findsOneWidget);
    await tester.tap(find.text('Profil dan periode'));
    await tester.pumpAndSettle();
    expect(find.text('28 Feb 1998'), findsOneWidget);
    await tester.tap(find.text('Pria'));
    await tester.tap(find.byTooltip('Hapus tanggal'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    final sent = api.requests.lastWhere((r) => r.method == 'PATCH').data as Map;
    expect(sent['gender'], 'male');
    expect(sent['birth_place'], 'Bandung');
    expect(sent['birth_date'], '');
  });

  testWidgets('fits a small phone with large text', (tester) async {
    final handle = tester.ensureSemantics();
    for (final health in [_known, healthReply(completeness: (0, 1, null))]) {
      await _open(tester, _api(health: [health]), '/wawasan', textScale: 2);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.pumpWidget(const SizedBox());
    }
    await _open(tester, _api(), '/akun', textScale: 2);
    await tester.tap(find.text('Profil dan periode'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
