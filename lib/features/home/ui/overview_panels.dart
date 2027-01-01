import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/format.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/display.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../accounts/data/account.dart';
import '../../overview/data/overview.dart';
import '../../overview/state/overview_view_model.dart';
import '../../plan/data/budget.dart';
import '../../plan/state/budgets_view_model.dart';
import '../../plan/ui/budget_section.dart';
import '../../spending/ui/spending_screen.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/state/transactions_view_model.dart';

/// Where the money went, or why that is not there yet.
class OverviewPanels extends ConsumerWidget {
  const OverviewPanels({super.key, required this.accounts});

  final List<Account> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(overviewProvider);
    final sync = ref.watch(syncProvider);
    if (overview == null) {
      return sync.error != null && !sync.busy
          ? ErrorPanel(
              message: sync.error!.message,
              onRetry: () => unawaited(ref.read(syncProvider.notifier).sync()),
            )
          : const _Skeleton();
    }
    final open = [
      for (final account in accounts)
        if (overview.toReconcile.contains(account.id)) account,
    ];
    final over = [
      for (final b in ref.watch(budgetsProvider).value ?? const <Budget>[])
        if (b.figures?.status == BudgetStatus.over) b,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        _Period(overview),
        if (over.isNotEmpty) _OverBudget(over),
        if (open.isNotEmpty) _ToReconcile(open),
      ],
    );
  }
}

class _Period extends ConsumerWidget {
  const _Period(this.overview);

  final Overview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    final o = overview;
    // Came in before the period that it counts in.
    final early = {
      for (final t
          in ref.watch(transactionsProvider).value ?? const <Transaction>[])
        if (t.countsOn case final day?
            when !t.deleted &&
                t.occurredAt.isBefore(o.start) &&
                !day.isBefore(o.start) &&
                !day.isAfter(o.end))
          DateUtils.dateOnly(t.occurredAt),
    };
    final figures = Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Semantics(
                header: true,
                child: Text('Ke mana uang Anda', style: text.titleMedium),
              ),
              Text(formatRange(o.start, o.end), style: quiet),
            ],
          ),
          const SizedBox(height: 10),
          if (o.isEmpty)
            Text(
              'Belum ada catatan di periode ini. Ringkasannya muncul setelah '
              'Anda mencatat pemasukan atau pengeluaran.',
              style: TextStyle(color: artaColors.onSurfaceVariant),
            )
          else ...[
            FactRow(
              'Pemasukan',
              o.income == 0 ? 'Belum ada' : formatRupiah(o.income),
            ),
            if (early.isNotEmpty)
              Text(
                'Termasuk gaji yang masuk '
                '${early.map(formatDayMonth).join(' dan ')}.',
                style: quiet,
              ),
            _Part('Kebutuhan', o.needs),
            _Part('Keinginan', o.wants),
            _Part(
              'Tabungan',
              o.savings,
              note: o.savings.amount < 0
                  ? 'Simpanan terpakai atau utang bertambah.'
                  : null,
            ),
            _Part(
              'Belum dialokasikan',
              o.unallocated,
              isRest: true,
              note: o.unallocated.amount < 0
                  ? 'Uang harian yang keluar lebih banyak dari yang masuk.'
                  : null,
            ),
          ],
          if (o.unrecordedOut > 0)
            FactRow('Keluar, belum tercatat', formatRupiah(o.unrecordedOut)),
          if (o.unrecordedIn > 0)
            FactRow('Masuk, belum tercatat', formatRupiah(o.unrecordedIn)),
        ],
      ),
    );
    return Panel(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [figures, const SpendingEntry()],
      ),
    );
  }
}

/// One part of the income: its amount, its share, and a bar of that share.
class _Part extends StatelessWidget {
  const _Part(this.label, this.part, {this.note, this.isRest = false});

  final String label;
  final OverviewPart part;
  final String? note;

  /// What went nowhere yet stands back behind what did.
  final bool isRest;

  @override
  Widget build(BuildContext context) {
    final percent = part.percent;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FactRow(
            label,
            [
              formatRupiah(part.amount),
              if (percent != null) formatPercent(percent),
            ].join(' · '),
          ),
          if (percent != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ShareBar(
                percent,
                color: isRest ? artaColors.outline : null,
              ),
            ),
          if (note case final note?)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: AmountText(
                note,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: artaColors.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _OverBudget extends StatelessWidget {
  const _OverBudget(this.budgets);

  final List<Budget> budgets;

  /// The rest is in Rencana.
  static const _shown = 3;

  @override
  Widget build(BuildContext context) => PanelGroup(
    'Melebihi anggaran${budgets.length > _shown ? ' · ${budgets.length}' : ''}',
    children: [for (final b in budgets.take(_shown)) BudgetRow(b)],
  );
}

class _ToReconcile extends StatelessWidget {
  const _ToReconcile(this.accounts);

  final List<Account> accounts;

  /// More at once would push the wallets away; the next one moves up.
  static const _shown = 3;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.only(top: 16, bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: GroupLabel(
            'Belum dicocokkan periode ini'
            '${accounts.length > _shown ? ' · ${accounts.length}' : ''}',
          ),
        ),
        for (final account in accounts.take(_shown))
          PanelRow(
            key: ValueKey(account.id),
            leading: const IconTile(Icons.balance_rounded),
            title: account.name,
            subtitle: account.reconciledAt == null
                ? 'Belum pernah dicocokkan'
                : 'Terakhir ${formatDate(account.reconciledAt!)}',
            onTap: () => context.go('/dompet/${account.id}'),
          ),
      ],
    ),
  );
}

/// The shape of the first card, so nothing jumps when the numbers arrive.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat ringkasan',
    excludeSemantics: true,
    child: Skeletonizer(
      effect: skeletonEffect(context),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const Text('Ke mana uang Anda'),
            for (final part in ['Kebutuhan', 'Keinginan', 'Tabungan'])
              Text('$part Rp1.000.000'),
          ],
        ),
      ),
    ),
  );
}
