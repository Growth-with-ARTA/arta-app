import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/row_type.dart';
import '../../../core/session/session_view_model.dart';
import '../../../core/sync/local_store.dart';
import '../../transactions/state/transactions_view_model.dart';
import 'recurring_view_model.dart';

typedef Reminder = ({String title, DateTime at});

/// The notifications of this phone.
abstract interface class Reminders {
  /// Asks the user, unless they answered before.
  Future<bool> allowed();

  /// Puts these in place of all earlier ones.
  Future<void> replaceWith(List<Reminder> reminders);
}

/// Null where there are none: the web cannot plan ahead without a push server.
final remindersProvider = Provider<Reminders?>(
  (_) => !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? _AndroidReminders()
      : null,
);

final reminderSettingProvider =
    NotifierProvider<ReminderSettingViewModel, bool>(
      ReminderSettingViewModel.new,
    );

/// Whether the user wants to be reminded on this device. Off until they ask.
class ReminderSettingViewModel extends Notifier<bool> {
  static const _on = 'on';

  @override
  bool build() => ref.watch(localFactProvider(FactName.reminders)).value == _on;

  /// False when the phone does not allow it.
  Future<bool> set(bool on) async {
    if (on && !await ref.read(remindersProvider)!.allowed()) return false;
    final store = await ref.read(localStoreProvider.future);
    await store?.writeFact(FactName.reminders, on ? _on : 'off');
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
  if (all == null ||
      !ref.watch(localFactProvider(FactName.reminders)).hasValue) {
    return;
  }
  final names = ref.watch(namesProvider);
  final now = DateTime.now();
  reminders.replaceWith([
    if (ref.watch(reminderSettingProvider))
      for (final r in all)
        if (_morning(r.nextDue) case final at when at.isAfter(now))
          (title: names.title(r), at: at),
  ]);
});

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
  Future<void> replaceWith(List<Reminder> reminders) => _last = _last
      .then((_) => _replaceWith(reminders))
      .catchError((Object error) {
        // A phone without reminders is still a working ARTA.
        debugPrint('Reminders: $error');
      });

  Future<void> _replaceWith(List<Reminder> reminders) async {
    await _ready;
    await _plugin.cancelAllPendingNotifications();
    for (final (id, reminder) in reminders.take(_most).indexed) {
      await _plugin.zonedSchedule(
        id: id,
        title: reminder.title,
        body: 'Jatuh tempo hari ini. Buka ARTA untuk mengonfirmasi.',
        // The moment itself, so no database of time zones is needed.
        scheduledDate: tz.TZDateTime.from(reminder.at, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'jatuh_tempo',
            'Jatuh tempo',
            channelDescription: 'Transaksi berulang yang perlu dikonfirmasi',
            visibility: NotificationVisibility.private,
          ),
        ),
        // Some minutes late is fine, and needs no special permission.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
