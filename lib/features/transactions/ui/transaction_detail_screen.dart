import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/local_row.dart';
import '../../../core/sync/row_actions.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../categories/data/category.dart';
import '../../categories/state/categories_view_model.dart';
import '../../payday/state/late_salary.dart';
import '../../payday/ui/late_salary_sheet.dart';
import '../../profile/state/me_view_model.dart';
import '../data/transaction.dart';
import '../state/transactions_view_model.dart';
import 'record_form.dart';

class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen(this.id, {super.key});

  final String id;

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Transaction transaction,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final actions = ref.read(rowActionsProvider);
    await actions.change(RowType.transaction, transaction.row, {
      'deleted': true,
    });
    router.go('/transaksi');
    showMessage(
      messenger,
      'Transaksi dihapus.',
      onUndo: () =>
          actions.changeLatest(RowType.transaction, id, {'deleted': false}),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final names = ref.watch(namesProvider);
    final transaction =
        (ref.watch(transactionsProvider).value ?? const <Transaction>[])
            .where((t) => t.id == id)
            .firstOrNull;
    final me = ref.watch(meProvider);
    final late = switch (transaction) {
      final t? when t.type == TransactionType.income && me != null =>
        t.countsOn != null
            ? LateSalary.of(t, me)
            : LateSalary.find(
                me: me,
                day: t.occurredAt,
                categoryId: t.categoryId,
                categories:
                    ref.watch(categoriesProvider).value ?? const <Category>[],
                recorded: const [],
              ),
      _ => null,
    };
    return ArtaPage(
      title: transaction == null ? 'Transaksi' : names.title(transaction),
      backTo: hasTwoPanes(context) ? null : '/transaksi',
      onRefresh: ref.read(syncProvider.notifier).sync,
      children: [
        if (transaction == null)
          WhenReady(
            type: RowType.transaction,
            builder: (_) => const EmptyPanel(
              icon: Icons.search_off_rounded,
              text: 'Transaksi ini tidak ditemukan.',
            ),
          )
        else ...[
          if (transaction.row.hasProblem)
            ProblemPanel(
              type: RowType.transaction,
              row: transaction.row,
              facts: (row) => names.facts(Transaction(row)),
            ),
          PanelColumns(
            children: [
              Panel(
                child: Column(
                  spacing: 6,
                  children: [
                    GroupLabel(transaction.type.label),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AmountText(
                        transaction.signedAmount,
                        style: text.displaySmall?.copyWith(
                          color: transaction.type == TransactionType.income
                              ? artaColors.tertiary
                              : null,
                        ),
                      ),
                    ),
                    if (transaction.row.mark == SyncMark.waiting)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: InfoChip(
                          icon: markIcon(SyncMark.waiting),
                          label: markLabel(SyncMark.waiting)!,
                        ),
                      ),
                  ],
                ),
              ),
              Panel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // The amount is in the card above.
                    for (final (label, value)
                        in names.facts(transaction).skip(1))
                      // The row below says it with the period.
                      if (late == null || label != Names.countsLabel)
                        FactRow(label, value),
                  ],
                ),
              ),
            ],
          ),
          if (late != null) _CountsFor(transaction, late),
          PanelColumns(
            children: [
              if (transaction.type == TransactionType.adjustment)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'Selisih saat saldo dicocokkan. Ingat rinciannya? Hapus '
                    'penyesuaian ini, catat transaksinya, lalu cocokkan lagi.',
                    style: text.bodySmall?.copyWith(
                      color: artaColors.onSurfaceVariant,
                    ),
                    textAlign: prose(context),
                  ),
                )
              else
                Pressable(
                  child: FilledButton(
                    // A problem has a white button of its own.
                    style: transaction.row.hasProblem ? quietButton : null,
                    onPressed: () => showRecordForm(context, edit: transaction),
                    child: const Text('Ubah'),
                  ),
                ),
              Pressable(
                child: FilledButton(
                  style: quietButton,
                  onPressed: () => _delete(context, ref, transaction),
                  child: const Text('Hapus'),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The period that an income counts in, which can be the one after it arrived.
class _CountsFor extends StatelessWidget {
  const _CountsFor(this.income, this.late);

  final Transaction income;
  final LateSalary late;

  @override
  Widget build(BuildContext context) {
    final next = late.isNext(income.countsOn);
    final start = next ? late.next : late.start;
    return Panel(
      padding: EdgeInsets.zero,
      child: PanelRow(
        leading: IconTile(
          next ? Icons.event_available_rounded : Icons.event_rounded,
        ),
        title: switch (monthOf(start)) {
          final month? => 'Dihitung untuk $month',
          null => 'Dihitung mulai ${formatDayMonth(start)}',
        },
        subtitle: next
            ? 'Masuk ${formatDate(income.occurredAt)}'
            : 'Sesuai tanggal masuknya',
        opensPage: !income.row.hasProblem,
        onTap: income.row.hasProblem
            ? null
            : () => showLateSalary(
                context,
                late,
                id: income.id,
                amount: income.amount,
                next: next,
              ),
      ),
    );
  }
}
