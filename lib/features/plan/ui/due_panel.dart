import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_view_model.dart';
import '../../../shared/display.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../transactions/data/recurring.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../data/wish.dart';
import '../state/recurring_view_model.dart';
import '../state/wishes_view_model.dart';
import 'occurrence_sheet.dart';
import 'wish_section.dart';

/// What came round and waits for a yes, and the wishes to decide on, above
/// [child]. Only [child], without a gap in its place, when all is settled.
class DuePanel extends ConsumerWidget {
  const DuePanel({required this.child, super.key});

  final Widget child;

  /// More at once would push everything else away; the next one moves up.
  static const _shown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Looks at the clock again after every sync, also past midnight.
    ref.watch(syncProvider);
    final now = DateTime.now();
    final names = ref.watch(namesProvider);
    final due = [
      for (final r in ref.watch(recurringProvider).value ?? const <Recurring>[])
        if (r.isDue(now) && !r.row.hasProblem) r,
    ];
    final wishes = [
      for (final w in ref.watch(wishesProvider).value ?? const <Wish>[])
        if (w.isDue(now) && !w.row.hasProblem) w,
    ];
    if (due.isEmpty && wishes.isEmpty) return child;
    final panel = Panel(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: GroupLabel(
              'Menunggu konfirmasi'
              '${due.length > _shown ? ' · ${due.length}' : ''}',
            ),
          ),
          for (final r in due.take(_shown))
            MoneyRow(
              key: ValueKey(r.id),
              row: r.row,
              icon: names.icon(r),
              title: names.title(r),
              about: r.dueLabel(now),
              amount: r.signedAmount,
              onTap: () => showOccurrence(context, r),
            ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        if (due.isNotEmpty) panel,
        if (wishes.isNotEmpty)
          PanelGroup(
            'Masih ingin membelinya?'
            '${wishes.length > _shown ? ' · ${wishes.length}' : ''}',
            children: [
              for (final w in wishes.take(_shown))
                WishRow(w, key: ValueKey(w.id)),
            ],
          ),
        child,
      ],
    );
  }
}
