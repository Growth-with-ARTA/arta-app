import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/row_type.dart';
import '../../../core/session/session_view_model.dart';
import '../../../core/sync/local_store.dart';
import '../../transactions/state/transactions_view_model.dart';
import 'recurring_view_model.dart';
import 'wishes_view_model.dart';

typedef Reminder = ({String title, String body, DateTime at});

/// The notifications of this phone.
abstract interface class Reminders {
  /// Asks the user, unless they answered before.
  Future<bool> allowed();

  /// Puts these in place of all earlier ones. [daily] is the first of one that
  /// comes back every day.
  Future<void> replaceWith(List<Reminder> reminders, {DateTime? daily});
}

/// Null where there are none: the web cannot plan ahead without a push server.
final remindersProvider = Provider<Reminders?>(
  (_) => !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? _AndroidReminders()
      : null,
);

final reminderSettingProvider =
    NotifierProvider.family<ReminderSettingViewModel, bool, FactName>(
      ReminderSettingViewModel.new,
    );

/// Whether the user wants one kind of reminder on this device.
class ReminderSettingViewModel extends Notifier<bool> {
  ReminderSettingViewModel(this._fact);

  final FactName _fact;
  static const _on = 'on';

  @override
  bool build() => ref.watch(localFactProvider(_fact)).value == _on;

  /// False when the phone does not allow it.
  Future<bool> set(bool on) async {
    if (on && !await ref.read(remindersProvider)!.allowed()) return false;
    final store = await ref.read(localStoreProvider.future);
    await store?.writeFact(_fact, on ? _on : 'off');
    return true;
  }
}

/// Keeps the notifications in step with what is planned. ArtaApp listens to it.
final reminderPlanProvider = Provider<void>((ref) {
  final reminders = ref.watch(remindersProvider);
  if (reminders == null) return;
  final status = ref.watch(sessionProvider.select((s) => s.status));
  if (status == SessionStatus.signedOut) {
    reminders.replaceWith(const []);
    return;
  }
  // Until the rows are read, what was planned before still holds.
  final all = ref.watch(recurringProvider).value;
  final wishes = ref.watch(wishesProvider).value;
  final daily = ref.watch(localFactProvider(FactName.dailyReminder));
  if (all == null ||
      wishes == null ||
      !daily.hasValue ||
      !ref.watch(localFactProvider(FactName.reminders)).hasValue) {
    return;
  }
  // The phone asks once, when there is something worth keeping complete.
  if (daily.value == null &&
      ref.watch(
        transactionsProvider.select((t) => t.value?.isNotEmpty ?? false),
      )) {
    ref.watch(_askDailyProvider);
  }
  final names = ref.watch(namesProvider);
  final now = DateTime.now();
  reminders.replaceWith(
    [
      if (ref.watch(reminderSettingProvider(FactName.reminders))) ...[
        for (final r in all)
          if (_morning(r.nextDue) case final at when at.isAfter(now))
            (
              title: names.title(r),
              body: 'Jatuh tempo hari ini. Buka ARTA untuk mengonfirmasi.',
              at: at,
            ),
        for (final w in wishes)
          if (_morning(w.waitUntil) case final at
              when w.isWaiting && at.isAfter(now))
            (
              title: w.name,
              body: 'Masih ingin membelinya? Buka ARTA untuk memutuskan.',
              at: at,
            ),
      ],
    ]..sort((a, b) => a.at.compareTo(b.at)),
    daily: daily.value == ReminderSettingViewModel._on ? _evening(now) : null,
  );
});

/// Asks at most once while this account is open on the phone.
final _askDailyProvider = FutureProvider<void>((ref) async {
  final reminders = ref.watch(remindersProvider);
  final store = await ref.watch(localStoreProvider.future);
  if (reminders == null || store == null) return;
  await store.writeFact(
    FactName.dailyReminder,
    await reminders.allowed() ? ReminderSettingViewModel._on : 'off',
  );
});

/// The next 20.15.
DateTime _evening(DateTime now) {
  final today = DateTime(now.year, now.month, now.day, 20, 15);
  return today.isAfter(now)
      ? today
      : DateTime(now.year, now.month, now.day + 1, 20, 15);
}

DateTime _morning(DateTime day) => DateTime(day.year, day.month, day.day, 8);

class _AndroidReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();

  /// Android keeps up to 500 alarms per app; the nearest matter most.
  static const _most = 50;

  late final Future<void> _ready = _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_arta'),
    ),
  );

  /// One after the other, or an earlier list could overwrite a later one.
  Future<void> _last = Future.value();

  @override
  Future<bool> allowed() async {
    await _ready;
    return await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        false;
  }

  @override
  Future<void> replaceWith(List<Reminder> reminders, {DateTime? daily}) =>
      _last = _last.then((_) => _replaceWith(reminders, daily)).catchError((
        Object error,
      ) {
        // A phone without reminders is still a working ARTA.
        debugPrint('Reminders: $error');
      });

  Future<void> _replaceWith(List<Reminder> reminders, DateTime? daily) async {
    await _ready;
    await _plugin.cancelAllPendingNotifications();
    if (daily != null) {
      await _plugin.zonedSchedule(
        id: _most,
        title: 'Ada transaksi hari ini?',
        body: 'Catat sekarang sebelum lupa.',
        // Every day at this moment. Indonesia has no summer time to follow.
        scheduledDate: tz.TZDateTime.from(daily, tz.UTC),
        matchDateTimeComponents: DateTimeComponents.time,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'catat_harian',
            'Pengingat mencatat',
            channelDescription: 'Setiap malam pukul 20.15',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    for (final (id, reminder) in reminders.take(_most).indexed) {
      await _plugin.zonedSchedule(
        id: id,
        title: reminder.title,
        body: reminder.body,
        // The moment itself, so no database of time zones is needed.
        scheduledDate: tz.TZDateTime.from(reminder.at, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'jatuh_tempo',
            'Jatuh tempo',
            channelDescription:
                'Transaksi berulang dan keinginan yang menunggu jawaban',
            visibility: NotificationVisibility.private,
          ),
        ),
        // Some minutes late is fine, and needs no special permission.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
