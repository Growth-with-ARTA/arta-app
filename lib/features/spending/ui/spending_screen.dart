import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/format.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../categories/data/category.dart';
import '../../overview/state/overview_view_model.dart';
import '../../plan/state/budgets_view_model.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../../transactions/ui/record_form.dart';
import '../data/spending.dart';
import '../state/spending_view_model.dart';

String _title(Names names, SpendingPiece piece) => switch (piece.kind) {
  PieceKind.category => names.category(piece.categoryId),
  PieceKind.fee => 'Biaya admin dan bunga',
  PieceKind.debt => 'Pembayaran utang',
};

/// The way in, on Beranda: it already names the largest. Nothing while there is
/// nothing to open.
class SpendingEntry extends ConsumerWidget {
  const SpendingEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periods = ref.watch(spendingProvider);
    if (periods == null) return const SizedBox.shrink();
    final index = spendingToShow(periods);
    final names = ref.watch(namesProvider);
    final largest = [
      for (final piece in periods[index].pieces.take(3))
        if (piece.amount > 0) _title(names, piece),
    ];
    if (largest.isEmpty) return const SizedBox.shrink();
    return PanelRow(
      leading: const IconTile(Icons.travel_explore_rounded),
      title: 'Lihat rinciannya',
      subtitle:
          'Terbesar${index == 0 ? '' : ' periode lalu'}: ${largest.join(', ')}',
      onTap: () => context.go('/ke-mana'),
    );
  }
}

/// Where the money went: by category, in small amounts that add up, and what
/// was never written down.
class SpendingScreen extends ConsumerStatefulWidget {
  const SpendingScreen({super.key});

  @override
  ConsumerState<SpendingScreen> createState() => _SpendingScreenState();
}

class _SpendingScreenState extends ConsumerState<SpendingScreen> {
  int? _chosen;

  @override
  Widget build(BuildContext context) {
    final periods = ref.watch(spendingProvider);
    final sync = ref.watch(syncProvider);
    final offer = ref.watch(splitOfferProvider);
    return ArtaPage(
      title: 'Ke mana uang Anda',
      amounts: true,
      backTo: '/',
      status: const SyncStatus(),
      onRefresh: ref.read(syncProvider.notifier).sync,
      children: [
        if (periods == null)
          sync.busy
              ? const _Skeleton()
              : ErrorPanel(
                  message:
                      sync.error?.message ??
                      'Rinciannya belum tersedia dari server. Coba lagi nanti.',
                  onRetry: () =>
                      unawaited(ref.read(syncProvider.notifier).sync()),
                )
        else if (periods.every((p) => p.isEmpty))
          EmptyPanel(
            icon: Icons.travel_explore_rounded,
            text:
                'Belum ada pengeluaran yang tercatat. Mulai dari yang terakhir '
                'Anda bayar.',
            action: Pressable(
              child: FilledButton(
                onPressed: () => showRecordForm(context),
                child: const Text('Catat pengeluaran'),
              ),
            ),
          )
        else
          ..._period(periods, offer),
      ],
    );
  }

  List<Widget> _period(List<Spending> periods, Category? offer) {
    final chosen = _chosen ?? spendingToShow(periods);
    final index = chosen < periods.length ? chosen : 0;
    final shown = periods[index];
    return [
      if (periods.length > 1)
        Segments(
          label: 'Periode',
          options: const [(0, 'Periode ini', null), (1, 'Periode lalu', null)],
          selected: index,
          onSelect: (value) => setState(() => _chosen = value),
        ),
      PanelColumns(
        children: [
          _Total(shown, isRunning: index == 0),
          if (shown.pieces.isNotEmpty) _Pieces(shown),
          // After the answer, so that it is not in the way.
          if (offer != null || shown.smallCount > 0)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
              children: [
                if (shown.smallCount > 0) _Small(shown),
                if (offer != null) _SplitOffer(offer),
              ],
            ),
        ],
      ),
    ];
  }
}

class _Total extends ConsumerWidget {
  const _Total(this.spending, {required this.isRunning});

  final Spending spending;
  final bool isRunning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    final open = isRunning
        ? ref.watch(overviewProvider)?.toReconcile.length ?? 0
        : 0;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text('Pengeluaran', style: text.titleMedium),
                Text(formatRange(spending.start, spending.end), style: quiet),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AmountText(
                    formatRupiah(spending.total),
                    style: text.displaySmall,
                  ),
                ),
                if (spending.previous case final previous?)
                  AmountText(
                    'Periode sebelumnya ${formatRupiah(previous)}'
                    '${isRunning ? ', dihitung penuh' : ''}',
                    style: quiet,
                  ),
              ],
            ),
          ),
          if (spending.unrecordedOut > 0) ...[
            FactRow('Belum tercatat', formatRupiah(spending.unrecordedOut)),
            Text(
              'Uang ini keluar menurut saldo Anda, tetapi belum diketahui untuk '
              'apa.',
              style: quiet,
            ),
          ],
          if (open > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: IconLine(
                Icons.balance_rounded,
                '$open dompet belum dicocokkan, jadi mungkin masih ada yang '
                'belum tercatat.',
              ),
            ),
        ],
      ),
    );
  }
}

class _Pieces extends ConsumerWidget {
  const _Pieces(this.spending);

  final Spending spending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(namesProvider);
    return PanelGroup(
      'Menurut kategori',
      children: [
        for (final p in spending.pieces)
          AmountRow(
            key: ValueKey((p.kind, p.categoryId)),
            leading: IconTile(switch (p.kind) {
              PieceKind.category =>
                names.categoryIcon(p.categoryId) ?? Icons.label_rounded,
              PieceKind.fee => Icons.receipt_rounded,
              PieceKind.debt => Icons.credit_score_rounded,
            }),
            title: _title(names, p),
            amount: formatRupiah(p.amount),
            about: [
              if (p.count > 0)
                [
                  '${p.count} kali',
                  if (p.percent case final percent?) formatPercent(percent),
                ].join(' · '),
              if (p.previous case final before?)
                before == 0
                    ? 'Sebelumnya tidak ada'
                    : 'Sebelumnya ${formatRupiah(before)}',
            ].join('\n'),
            below: p.amount > 0 && p.percent != null
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ShareBar(p.percent!),
                  )
                : null,
            onTap: p.categoryId == null
                ? null
                : () => context.go('/ke-mana/${p.categoryId}'),
          ),
      ],
    );
  }
}

class _Small extends ConsumerWidget {
  const _Small(this.spending);

  final Spending spending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(namesProvider);
    return PanelGroup(
      'Kecil tetapi sering',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
          child: AmountText(
            '${spending.smallCount} pengeluaran, masing-masing paling besar '
            '${formatRupiah(spending.smallLimit)}. Jumlahnya '
            '${formatRupiah(spending.smallTotal)}.'
            '${spending.often.isEmpty ? ' Belum ada yang muncul 3 kali.' : ''}',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: artaColors.onSurfaceVariant),
          ),
        ),
        for (final h in spending.often)
          AmountRow(
            key: ValueKey((h.merchant, h.categoryId)),
            leading: IconTile(
              names.categoryIcon(h.categoryId) ?? Icons.label_rounded,
            ),
            title: h.merchant.isEmpty
                ? names.category(h.categoryId)
                : h.merchant,
            about: [
              '${h.count} kali',
              h.merchant.isEmpty
                  ? 'tanpa nama tempat'
                  : names.category(h.categoryId),
            ].join(' · '),
            amount: formatRupiah(h.amount),
          ),
      ],
    );
  }
}

class _SplitOffer extends ConsumerStatefulWidget {
  const _SplitOffer(this.category);

  final Category category;

  @override
  ConsumerState<_SplitOffer> createState() => _SplitOfferState();
}

class _SplitOfferState extends ConsumerState<_SplitOffer> {
  bool _busy = false;

  Future<void> _do(Future<void> Function() work) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await work();
    } catch (_) {
      showMessage(messenger, 'Belum tersimpan. Coba lagi.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _split() {
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final category = widget.category;
    final hasOld = ref.read(movableProvider(category.id)).isNotEmpty;
    return _do(() async {
      await ref.read(spendingActionsProvider).split(category);
      showMessage(messenger, 'Empat kategori baru ditambahkan.');
      if (hasOld) router.go('/ke-mana/${category.id}');
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hasBudget = (ref.watch(budgetsProvider).value ?? const []).any(
      (b) => b.categoryId == widget.category.id,
    );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Semantics(
            header: true,
            child: Text('Pecah $shopping?', style: text.titleMedium),
          ),
          Text(
            'Supaya lebih jelas, tambahkan ${shoppingParts.take(3).join(', ')}, '
            'dan ${shoppingParts.last}. Transaksi lama tetap di $shopping '
            'sampai Anda memindahkannya.'
            '${hasBudget ? ' Anggaran $shopping hanya menghitung yang masih di sana, jadi yang terpakai akan turun setelah dipindahkan.' : ''}',
            style: TextStyle(color: artaColors.onSurfaceVariant),
          ),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: Pressable(
                  child: FilledButton(
                    style: quietButton,
                    onPressed: _busy
                        ? null
                        : () => _do(
                            ref.read(spendingActionsProvider).declineSplit,
                          ),
                    child: const Text('Tidak perlu'),
                  ),
                ),
              ),
              Expanded(
                child: Pressable(
                  child: FilledButton(
                    onPressed: _busy ? null : _split,
                    child: const Text('Pecah'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The shape of the first card, so nothing jumps when the numbers arrive.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat rincian pengeluaran',
    excludeSemantics: true,
    child: Skeletonizer(
      effect: skeletonEffect(context),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const Text('Pengeluaran'),
            Text(
              'Rp1.000.000',
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ],
        ),
      ),
    ),
  );
}
