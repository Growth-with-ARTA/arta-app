import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../core/sync/row_actions.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../transactions/data/recurring.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../../transactions/ui/record_form.dart';
import '../state/recurring_view_model.dart';
import '../state/reminders.dart';
import 'budget_section.dart';
import 'due_panel.dart';
import 'goal_section.dart';
import 'plan_calendar.dart';

/// What is ahead: a calendar, budgets, goals, and what comes back.
class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(recurringProvider).value ?? const <Recurring>[];
    final names = ref.watch(namesProvider);
    final now = DateTime.now();
    return ArtaPage(
      title: 'Rencana',
      onRefresh: ref.read(syncProvider.notifier).sync,
      status: const SyncStatus(),
      children: [
        WhenReady(
          type: RowType.recurring,
          builder: (context) => PanelColumns(
            two: const [0, 1, 1],
            children: [
              DuePanel(
                child: PlanCalendar(
                  onOpen: (r) => showArtaSheet<void>(
                    context,
                    (_) => _RecurringSheet(r.id),
                  ),
                ),
              ),
              const BudgetSection(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [
                  const GoalSection(),
                  if (all.isEmpty)
                    EmptyPanel(
                      icon: Icons.event_repeat_rounded,
                      text:
                          'Gaji, tagihan, dan cicilan cukup ditulis sekali. Saat '
                          'jatuh tempo ARTA bertanya, dan baru mencatat setelah '
                          'Anda menjawab ya.',
                      action: Pressable(
                        child: FilledButton(
                          onPressed: () => showRecurringForm(context),
                          child: const Text('Tambah transaksi berulang'),
                        ),
                      ),
                    )
                  else ...[
                    PanelGroup(
                      'Transaksi berulang',
                      children: [
                        for (final r in all)
                          MoneyRow(
                            key: ValueKey(r.id),
                            row: r.row,
                            icon: names.icon(r),
                            title: names.title(r),
                            about: '${r.rhythmLabel} · ${r.dueLabel(now)}',
                            amount: r.signedAmount,
                            onTap: () => showArtaSheet<void>(
                              context,
                              (_) => _RecurringSheet(r.id),
                            ),
                          ),
                        PanelRow(
                          leading: const IconTile(Icons.add_rounded),
                          title: 'Tambah transaksi berulang',
                          opensPage: false,
                          onTap: () => showRecurringForm(context),
                        ),
                      ],
                    ),
                    if (ref.watch(remindersProvider) != null) const _RemindMe(),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// On a phone only: a notification in the morning.
class _RemindMe extends ConsumerWidget {
  const _RemindMe();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Panel(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
    child: SwitchLine(
      title: 'Ingatkan di HP ini',
      explanation:
          'Notifikasi pagi hari saat jatuh tempo, tanpa menyebut nominal.',
      value: ref.watch(reminderSettingProvider),
      onChanged: (on) async {
        final messenger = ScaffoldMessenger.of(context);
        if (!await ref.read(reminderSettingProvider.notifier).set(on)) {
          showMessage(
            messenger,
            'Notifikasi ARTA belum diizinkan. Nyalakan di pengaturan HP.',
          );
        }
      },
    ),
  );
}

class _RecurringSheet extends ConsumerWidget {
  const _RecurringSheet(this.id);

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref
        .watch(recurringProvider)
        .value
        ?.where((r) => r.id == id)
        .firstOrNull;
    if (r == null) return const Text('Transaksi berulang ini sudah dihapus.');
    final names = ref.watch(namesProvider);
    void close() => Navigator.of(context).pop();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Semantics(
          header: true,
          child: Text(
            names.title(r),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        ProblemPanel(
          type: RowType.recurring,
          row: r.row,
          facts: (row) => Recurring(row).facts(names),
          onDone: close,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (label, value) in r.facts(names)) FactRow(label, value),
          ],
        ),
        Pressable(
          child: FilledButton(
            style: r.row.hasProblem ? quietButton : null,
            onPressed: () {
              final host = Navigator.of(context, rootNavigator: true).context;
              close();
              showRecurringForm(host, edit: r);
            },
            child: const Text('Ubah'),
          ),
        ),
        Pressable(
          child: FilledButton(
            style: quietButton,
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final actions = ref.read(rowActionsProvider);
              close();
              await actions.change(RowType.recurring, r.row, {'deleted': true});
              showMessage(
                messenger,
                'Tidak berulang lagi. Yang sudah tercatat tetap ada.',
                onUndo: () => actions.changeLatest(RowType.recurring, id, {
                  'deleted': false,
                }),
              );
            },
            child: const Text('Hapus'),
          ),
        ),
      ],
    );
  }
}
