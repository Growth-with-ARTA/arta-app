import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../data/transaction.dart';
import '../state/transactions_view_model.dart';
import 'filter_sheet.dart';
import 'record_form.dart';
import 'transaction_detail_screen.dart';

class TransactionsLayout extends ConsumerWidget {
  const TransactionsLayout({
    super.key,
    required this.selectedId,
    required this.child,
  });

  final String? selectedId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TwoPanes(
    list: _TransactionList(
      selectedId:
          selectedId ?? ref.watch(filteredTransactionsProvider).firstOrNull?.id,
    ),
    child: child,
  );
}

/// /transaksi: the list, or on a wide screen the latest one beside it.
class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!hasTwoPanes(context)) return const _TransactionList();
    final latest = ref.watch(filteredTransactionsProvider).firstOrNull;
    return latest == null
        ? const SizedBox.shrink()
        : TransactionDetailScreen(latest.id);
  }
}

class _TransactionList extends ConsumerWidget {
  const _TransactionList({this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready =
        ref.watch(listPhaseProvider(RowType.transaction)) == ListPhase.ready;
    final filter = ref.watch(transactionFilterProvider);
    final days = <DateTime, List<Transaction>>{};
    for (final t in ref.watch(filteredTransactionsProvider)) {
      (days[DateUtils.dateOnly(t.occurredAt)] ??= []).add(t);
    }
    return ArtaPage(
      title: 'Transaksi',
      amounts: true,
      // The sidebar has it already.
      action: MediaQuery.sizeOf(context).width >= wideWidth
          ? null
          : Pressable(
              child: IconButton.filled(
                tooltip: 'Catat',
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(48),
                  padding: EdgeInsets.zero,
                ),
                onPressed: () => showRecordForm(context),
                icon: const Icon(Icons.add_rounded, size: 24),
              ),
            ),
      onRefresh: ref.read(syncProvider.notifier).sync,
      status: const SyncStatus(),
      children: [
        if (!ready)
          WhenReady(
            type: RowType.transaction,
            builder: (_) => const SizedBox.shrink(),
          )
        else ...[
          if (days.isNotEmpty || !filter.isEmpty) const FilterBar(),
          if (days.isEmpty)
            filter.isEmpty
                ? EmptyPanel(
                    icon: Icons.receipt_long_rounded,
                    text:
                        'Belum ada catatan. Mulai dengan pengeluaran terakhir '
                        'Anda: nominal, kategori, selesai.',
                    action: Pressable(
                      child: FilledButton(
                        onPressed: () => showRecordForm(context),
                        child: const Text('Catat pengeluaran'),
                      ),
                    ),
                  )
                : EmptyPanel(
                    icon: Icons.search_off_rounded,
                    text: 'Tidak ada transaksi yang cocok.',
                    action: Pressable(
                      child: FilledButton(
                        style: quietButton,
                        onPressed: () => ref
                            .read(transactionFilterProvider.notifier)
                            .set(const TransactionFilter()),
                        child: const Text('Hapus filter'),
                      ),
                    ),
                  ),
          for (final MapEntry(key: day, value: items) in days.entries)
            _Day(day, items, selectedId, key: ValueKey(day)),
        ],
      ],
    );
  }
}

class _Day extends ConsumerWidget {
  const _Day(this.day, this.items, this.selectedId, {super.key});

  final DateTime day;
  final List<Transaction> items;
  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(namesProvider);
    return Panel(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: AnimatedSize(
        duration: motion(context, 280),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: GroupLabel(formatDay(day, today: DateTime.now())),
            ),
            for (final t in items)
              MoneyRow(
                key: ValueKey(t.id),
                row: t.row,
                icon: names.icon(t),
                title: names.title(t),
                about: names.about(t),
                amount: t.signedAmount,
                amountColor: t.type == TransactionType.income
                    ? artaColors.tertiary
                    : null,
                selected: t.id == selectedId,
                onTap: () => context.go('/transaksi/${t.id}'),
              ),
          ],
        ),
      ),
    );
  }
}
