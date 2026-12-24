import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../app/fields.dart';
import '../../../app/motion.dart';
import '../../../app/surfaces.dart';
import '../../../app/sync_widgets.dart';
import '../../../app/theme.dart';
import '../../../core/format.dart';
import '../../../core/sync/local_store.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../accounts/data/account.dart';
import '../state/overview_view_model.dart';

/// What the user has and where it went, or why that is not there yet.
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        _Totals(overview, uncounted: ref.watch(unsentProvider).value ?? 0),
        _Period(overview),
        if (open.isNotEmpty) _ToReconcile(open),
      ],
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals(this.overview, {this.uncounted = 0});

  final Overview overview;
  final int uncounted;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: GroupLabel('Total uang')),
        const SizedBox(height: 6),
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: RollingCount(
              overview.totalMoney,
              format: formatRupiah,
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ),
        ),
        if (overview.totalDebt > 0)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Row(
              spacing: gap,
              children: [
                _Half('Total utang', overview.totalDebt),
                _Half('Posisi bersih', overview.net),
              ],
            ),
          ),
        if (uncounted > 0)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Center(
              child: InfoChip(
                icon: markIcon(SyncMark.waiting),
                label: '$uncounted perubahan belum dihitung',
              ),
            ),
          ),
      ],
    ),
  );
}

/// One of two equal halves below the total.
class _Half extends StatelessWidget {
  const _Half(this.label, this.amount);

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) => Expanded(
    child: MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: ShapeDecoration(color: chipFill, shape: smooth(16)),
        child: Column(
          spacing: 2,
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: artaColors.onSurfaceVariant),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatRupiah(amount),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Period extends StatelessWidget {
  const _Period(this.overview);

  final Overview overview;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    final o = overview;
    return Panel(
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
    final share = ((percent ?? 0) / 100).clamp(0.0, 1.0);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FactRow(
            label,
            [
              formatRupiah(part.amount),
              if (percent != null) '${percent < 0 ? '−' : ''}${percent.abs()}%',
            ].join(' · '),
          ),
          if (percent != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: TweenAnimationBuilder(
                tween: Tween(begin: 0.0, end: share),
                duration: motion(context, 420),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                    color: isRest ? artaColors.outline : artaColors.onSurface,
                    backgroundColor: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
              ),
            ),
          if (note case final note?)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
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
            '${accounts.length > _shown ? ' (${accounts.length})' : ''}',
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

/// The shape of the first two cards, so nothing jumps when the numbers arrive.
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
            const Text('Total uang'),
            Text(
              'Rp1.000.000',
              style: Theme.of(context).textTheme.displaySmall,
            ),
            const Text('Kebutuhan dan keinginan'),
          ],
        ),
      ),
    ),
  );
}
