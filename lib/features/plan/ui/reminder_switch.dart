import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../shared/inputs.dart';
import '../../../shared/surfaces.dart';
import '../state/reminders.dart';

/// Turns one kind of reminder on or off. Only shown where there are any.
class ReminderSwitch extends ConsumerWidget {
  const ReminderSwitch(
    this.fact, {
    super.key,
    required this.title,
    required this.explanation,
  });

  final FactName fact;
  final String title;
  final String explanation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: SwitchLine(
        title: title,
        explanation: explanation,
        value: ref.watch(reminderSettingProvider(fact)),
        onChanged: (on) async {
          final messenger = ScaffoldMessenger.of(context);
          final setting = ref.read(reminderSettingProvider(fact).notifier);
          if (!await setting.set(on)) {
            showMessage(
              messenger,
              'Notifikasi ARTA belum diizinkan. Nyalakan di pengaturan HP.',
            );
          }
        },
      ),
    );
  }
}
