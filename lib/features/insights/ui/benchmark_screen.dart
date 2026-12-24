import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../app/adaptive_shell.dart';
import '../../../app/fields.dart';
import '../../../app/motion.dart';
import '../../../app/surfaces.dart';
import '../../../app/sync_widgets.dart';
import '../../../app/theme.dart';
import '../../../core/format.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../categories/data/category.dart';
import '../../home/state/overview_view_model.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../../transactions/ui/record_form.dart';
import '../state/benchmark_view_model.dart';

/// The way in, on Wawasan.
class BenchmarkEntry extends ConsumerWidget {
  const BenchmarkEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(benchmarkProvider)?.now;
    return Panel(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: PanelRow(
        leading: const IconTile(Icons.pie_chart_rounded),
        title: '50/30/20',
        subtitle: now == null || now.income == 0
            ? 'Kebutuhan, keinginan, dan tabungan di samping pembandingnya'
            : 'Kebutuhan ${formatPercent(now.needs.percent!)}, '
                  'keinginan ${formatPercent(now.wants.percent!)}, '
                  'tabungan ${formatPercent(now.savings.percent!)}',
        onTap: () => context.go('/wawasan/50-30-20'),
      ),
    );
  }
}

/// Where the income went, next to 50/30/20 and to the period before. It
/// compares and does not judge.
class BenchmarkScreen extends ConsumerWidget {
  const BenchmarkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final benchmark = ref.watch(benchmarkProvider);
    final sync = ref.watch(syncProvider);
    return ArtaPage(
      title: '50/30/20',
      backTo: '/wawasan',
      status: const SyncStatus(),
      onRefresh: ref.read(syncProvider.notifier).sync,
      children: [
        if (benchmark == null)
          sync.busy
              ? const _Skeleton()
              : ErrorPanel(
                  message:
                      sync.error?.message ??
                      '50/30/20 belum tersedia dari server. Coba lagi nanti.',
                  onRetry: () =>
                      unawaited(ref.read(syncProvider.notifier).sync()),
                )
        else if (benchmark.now.isEmpty && benchmark.previous == null)
          EmptyPanel(
            icon: Icons.pie_chart_rounded,
            text:
                'Belum ada catatan di periode ini. Catat pemasukan dan '
                'pengeluaran untuk melihat pembagiannya.',
            action: Pressable(
              child: FilledButton(
                onPressed: () => showRecordForm(context),
                child: const Text('Catat transaksi'),
              ),
            ),
          )
        else ...[
          _Comparison(benchmark),
          for (final bucket in Bucket.values)
            if (benchmark.pieces.any((p) => p.bucket == bucket))
              _Pieces(bucket, [
                for (final p in benchmark.pieces)
                  if (p.bucket == bucket) p,
              ]),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Text(
            '50/30/20 adalah pembanding umum, bukan aturan. Pembagian yang pas '
            'bergantung pada keadaan Anda. ARTA bukan nasihat keuangan atau '
            'investasi.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: artaColors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

class _Comparison extends StatelessWidget {
  const _Comparison(this.benchmark);

  final Benchmark benchmark;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    final now = benchmark.now;
    final previous = benchmark.previous;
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
                child: Text('Pembagian pemasukan', style: text.titleMedium),
              ),
              Text(formatRange(now.start, now.end), style: quiet),
            ],
          ),
          const SizedBox(height: 10),
          FactRow(
            'Pemasukan',
            now.income == 0 ? 'Belum ada' : formatRupiah(now.income),
          ),
          if (now.income == 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Persentase dan pembandingnya muncul setelah ada pemasukan '
                'yang tercatat di periode ini.',
                style: quiet,
              ),
            ),
          _Part('Kebutuhan', now.needs, benchmark.needs, previous?.needs),
          _Part('Keinginan', now.wants, benchmark.wants, previous?.wants),
          _Part(
            'Tabungan',
            now.savings,
            benchmark.savings,
            previous?.savings,
            note: now.savings.amount < 0
                ? 'Simpanan terpakai atau utang bertambah.'
                : null,
          ),
          _Part(
            'Belum dialokasikan',
            now.unallocated,
            null,
            previous?.unallocated,
            note: now.unallocated.amount < 0
                ? 'Uang harian yang keluar lebih banyak dari yang masuk.'
                : null,
          ),
          if (previous != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Periode lalu, ${formatRange(previous.start, previous.end)}, '
                'dihitung penuh. Periode ini baru sampai catatan terakhir Anda.',
                style: quiet,
              ),
            ),
        ],
      ),
    );
  }
}

/// One part of the income, with what it is compared to.
class _Part extends StatelessWidget {
  const _Part(this.label, this.part, this.target, this.previous, {this.note});

  final String label;
  final OverviewPart part;

  /// Null for what is left, which has no benchmark.
  final Target? target;
  final OverviewPart? previous;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final percent = part.percent;
    final lines = [
      ?note,
      if ((percent, target) case (final percent?, final target?))
        // By what is on the screen, so 30% is never above 30%.
        '${switch (percent.compareTo(target.percent)) {
          < 0 => 'Di bawah',
          0 => 'Sama dengan',
          _ => 'Di atas',
        }} pembanding ${target.percent}% (${formatRupiah(target.amount)})',
      if (previous case final previous?) 'Periode lalu ${_figures(previous)}',
    ];
    return _ReadAs(
      [label, _figures(part), ...lines],
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            FactRow(label, _figures(part)),
            if (percent != null)
              ShareBar(
                percent,
                mark: target?.percent,
                color: target == null ? artaColors.outline : null,
              ),
            for (final line in lines)
              Text(
                line,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: artaColors.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}

String _figures(OverviewPart part) => [
  formatRupiah(part.amount),
  if (part.percent case final percent?) formatPercent(percent),
].join(' · ');

/// What the needs or the wants consist of.
class _Pieces extends ConsumerWidget {
  const _Pieces(this.bucket, this.pieces);

  final Bucket bucket;
  final List<Piece> pieces;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(namesProvider);
    return PanelGroup(
      'Rincian ${bucket.label.toLowerCase()}',
      children: [for (final p in pieces) _row(names, p)],
    );
  }

  Widget _row(Names names, Piece p) {
    final title = switch (p.kind) {
      PieceKind.category => names.category(p.categoryId),
      PieceKind.fee => 'Biaya admin dan bunga',
      PieceKind.debt => 'Pembayaran utang',
    };
    final amount = formatRupiah(p.amount);
    final about = [
      if (p.percent case final percent?)
        '${formatPercent(percent)} dari pemasukan',
      if (p.previous case final before?)
        before == 0
            ? 'Tidak ada di periode lalu'
            : 'Periode lalu ${formatRupiah(before)}',
    ];
    return _ReadAs(
      key: ValueKey((p.kind, p.categoryId)),
      [title, amount, ...about],
      child: AmountRow(
        leading: IconTile(switch (p.kind) {
          PieceKind.category =>
            names.categoryIcon(p.categoryId) ?? Icons.label_rounded,
          PieceKind.fee => Icons.receipt_rounded,
          PieceKind.debt => Icons.credit_score_rounded,
        }),
        title: title,
        about: about.join('\n'),
        amount: amount,
      ),
    );
  }
}

/// Lets a screen reader say what an amount is of before what it is compared to.
class _ReadAs extends StatelessWidget {
  const _ReadAs(this.parts, {super.key, required this.child});

  final List<String> parts;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    excludeSemantics: true,
    label: parts.join(', '),
    child: child,
  );
}

/// The shape of the first card, so nothing jumps when the numbers arrive.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat 50/30/20',
    excludeSemantics: true,
    child: Skeletonizer(
      effect: skeletonEffect(context),
      child: const Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FactRow('Pemasukan', 'Rp5.000.000'),
            _Part(
              'Kebutuhan',
              (amount: 2000000, percent: 40),
              (amount: 2500000, percent: 50),
              null,
            ),
            _Part(
              'Keinginan',
              (amount: 1000000, percent: 20),
              (amount: 1500000, percent: 30),
              null,
            ),
            _Part(
              'Tabungan',
              (amount: 1000000, percent: 20),
              (amount: 1000000, percent: 20),
              null,
            ),
          ],
        ),
      ),
    ),
  );
}
