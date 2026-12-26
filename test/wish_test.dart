import 'package:arta/app/router.dart';
import 'package:arta/core/format.dart';
import 'package:arta/features/plan/state/reminders.dart';
import 'package:arta/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

String _day(int offset) {
  final now = DateTime.now();
  return apiDate(DateTime(now.year, now.month, now.day + offset));
}

Map<String, Object?> _wish(
  String id, {
  String name = 'Sepeda lipat baru',
  int price = 4000000,
  String current = 'Sepeda lama, rem aus',
  int? repair = 250000,
  int due = 0,
  String status = 'waiting',
}) => {
  'id': id,
  'version': 1,
  'name': name,
  'price': price,
  'current': current,
  'repair_cost': repair,
  'reason': '',
  'wait_until': _day(due),
  'status': status,
  'deleted': false,
};

FakeApi _api(
  List<Map<String, Object?>> wishes, {
  Map<String, Object?>? figures,
}) => FakeApi({
  'refresh': [session(1)],
  'sync': [
    page(
      accounts: [walletJson('a', 'BRI')],
      categories: [categoryJson('h', 'Hiburan', bucket: 'wants')],
      wishes: wishes,
    ),
  ],
  'overview': [overviewReply(wishes: figures)],
  'wishes': [offline],
  'w': [offline],
  'x': [offline],
});

class _FakeReminders implements Reminders {
  List<Reminder> planned = [];

  @override
  Future<bool> allowed() async => true;

  @override
  Future<void> replaceWith(List<Reminder> reminders, {DateTime? daily}) async =>
      planned = reminders;
}

Future<void> _open(
  WidgetTester tester,
  FakeApi api, {
  String path = '/rencana',
  double textScale = 1,
  Reminders? reminders,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(textScale == 1 ? 390 : 360, 2400);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ArtaRoot(
      overrides: [
        ...fakeOverrides(api, MemoryTokenStore('refresh-0', '1'))..removeLast(),
        remindersProvider.overrideWithValue(reminders),
      ],
    ),
  );
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
      .read(routerProvider)
      .go(path);
  await tester.pumpAndSettle();
}

Finder _button(String label) => find.widgetWithText(FilledButton, label);
Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Map<String, Object?> _body(FakeApi api, String name) =>
    (api.to(name).last.data as Map).cast<String, Object?>();

void main() {
  testWidgets('a large price suggests a longer wait, without a connection', (
    tester,
  ) async {
    final api = _api(
      [],
      figures: {'long_wait_from': 500000, 'cancelled_total': 0, 'waiting': []},
    );
    await _open(tester, api);
    await _tap(tester, _button('Tunda keinginan'));
    await _tap(tester, _button('Simpan'));
    expect(find.text('Isi harganya.'), findsOneWidget);
    await tester.enterText(_field('Yang diinginkan'), 'Sepeda');
    await tester.enterText(_field('Harga penuh'), '499999');
    await tester.pumpAndSettle();
    expect(find.textContaining('disarankan 30 hari'), findsNothing);
    await tester.enterText(_field('Harga penuh'), '500000');
    await tester.pumpAndSettle();
    expect(find.textContaining('disarankan 30 hari'), findsOneWidget);
    await _tap(tester, _button('Simpan'));
    expect(_body(api, 'wishes')..remove('id'), {
      'name': 'Sepeda',
      'price': 500000,
      'current': '',
      'reason': '',
      'wait_until': _day(30),
    });
    expect(find.text('Menunggu sinkron'), findsWidgets);
  });

  testWidgets('home asks when the time is up, and buying fills the form', (
    tester,
  ) async {
    final api = _api(
      [_wish('w'), _wish('later', name: 'Topi', due: 3)],
      figures: {
        'long_wait_from': 500000,
        'cancelled_total': 0,
        'waiting': [
          {'wish_id': 'w', 'percent': 80},
        ],
      },
    );
    api.replies['transactions'] = [offline];
    await _open(tester, api, path: '/');
    expect(find.text('Masih ingin membelinya?'), findsOneWidget);
    expect(find.text('Topi'), findsNothing);
    await _tap(tester, find.text('Sepeda lipat baru'));
    expect(find.text('Sepeda lama, rem aus'), findsOneWidget);
    expect(find.text('Rp250.000'), findsOneWidget);
    expect(find.textContaining('80% dari rata-rata'), findsOneWidget);

    await _tap(tester, _button('Beli'));
    expect(api.to('wishes'), isEmpty);
    await _tap(tester, find.text('Hiburan'));
    await _tap(tester, _button('Simpan'));
    expect(_body(api, 'transactions')['amount'], 4000000);
    expect(_body(api, 'transactions')['note'], 'Sepeda lipat baru');
    expect(find.text('Masih ingin membelinya?'), findsNothing);
  });

  testWidgets('closing the form without recording decides nothing', (
    tester,
  ) async {
    final api = _api([_wish('w')]);
    await _open(tester, api, path: '/');
    await _tap(tester, find.text('Sepeda lipat baru'));
    await _tap(tester, _button('Beli'));
    Navigator.of(tester.element(_button('Simpan'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Masih ingin membelinya?'), findsOneWidget);
  });

  testWidgets('saving for it makes one goal, which undoing puts away', (
    tester,
  ) async {
    final api = _api([_wish('w')]);
    api.replies['goals'] = [offline];
    await _open(tester, api);
    await _tap(tester, find.text('Sepeda lipat baru').last);
    await _tap(tester, _button('Tabung dulu'));
    expect(find.text('Tujuan'), findsOneWidget);
    expect(find.text('Sudah diputuskan'), findsOneWidget);
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(find.text('Tujuan'), findsNothing);
    expect(find.text('Sudah diputuskan'), findsNothing);
    expect(find.text('Masih ingin membelinya?'), findsOneWidget);

    expect(_body(api, 'goals'), {
      'id': 'w',
      'name': 'Sepeda lipat baru',
      'kind': 'general',
      'target_amount': 4000000,
      'priority': 3,
      'status': 'active',
    });
  });

  testWidgets('one can wait longer, or decide early to leave it', (
    tester,
  ) async {
    final api = _api(
      [_wish('w'), _wish('x', name: 'Topi', due: 5, current: '', repair: null)],
      figures: {
        'long_wait_from': null,
        'cancelled_total': 90000,
        'waiting': [],
      },
    );
    await _open(tester, api);
    await _tap(tester, find.text('Sepeda lipat baru').last);
    await _tap(tester, _button('Tunggu lagi'));
    await _tap(tester, find.text('14 hari'));
    await _tap(tester, _button('Simpan'));
    expect(_body(api, 'w'), {'version': 1, 'wait_until': _day(14)});
    expect(find.text('Masih ingin membelinya?'), findsNothing);

    await _tap(tester, find.text('Topi'));
    expect(find.text('Yang sekarang'), findsNothing);
    expect(_button('Batal beli'), findsNothing);
    await _tap(tester, _button('Putuskan sekarang'));
    await _tap(tester, _button('Batal beli'));
    await _tap(tester, find.text('Sudah diputuskan'));
    expect(find.text('Batal beli: perkiraan Rp90.000'), findsOneWidget);
    expect(find.textContaining('tidak masuk total uang'), findsOneWidget);
    expect(find.text('Topi'), findsOneWidget);
  });

  testWidgets('the phone reminds of the ones still waiting', (tester) async {
    final reminders = _FakeReminders();
    await _open(
      tester,
      _api([
        _wish('w', due: 4),
        _wish('x', due: 2, name: 'Topi'),
        _wish('y', due: 3, status: 'cancelled'),
      ]),
      reminders: reminders,
    );
    await _tap(tester, find.text('Ingatkan di HP ini'));
    expect(reminders.planned.map((r) => r.title), [
      'Topi',
      'Sepeda lipat baru',
    ]);
    expect(reminders.planned.first.body, contains('memutuskan'));
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await _open(tester, _api([_wish('w')]), textScale: 2);
    await _tap(tester, find.text('Sepeda lipat baru').last);
    expect(_button('Tunggu lagi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
