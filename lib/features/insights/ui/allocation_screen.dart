import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/format.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../overview/data/overview.dart';
import '../../plan/data/goal.dart';
import '../../plan/state/goals_view_model.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../../transactions/ui/record_form.dart';
import '../state/allocation_view_model.dart';

/// The way in, on Wawasan.
class AllocationEntry extends ConsumerWidget {
  const AllocationEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(allocationProvider)?.plan;
    return PanelRow(
      leading: const IconTile(Icons.call_split_rounded),
      title: 'Rencana alokasi',
      subtitle: plan == null
          ? 'Saran pembagian uang, dengan alasannya'
          : 'Saran tabungan ${formatRupiah(plan.savings.amount)} per periode',
      onTap: () => context.go('/wawasan/rencana-alokasi'),
    );
  }
}

/// A suggestion for the income of one period, with why for each amount.
class AllocationScreen extends ConsumerWidget {
  const AllocationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allocation = ref.watch(allocationProvider);
    final sync = ref.watch(syncProvider);
    final plan = allocation?.plan;
    return ArtaPage(
      title: 'Rencana alokasi',
      amounts: true,
      backTo: '/wawasan',
      status: const SyncStatus(),
      onRefresh: ref.read(syncProvider.notifier).sync,
      children: [
        if (allocation == null)
          sync.busy
              ? const _Skeleton()
              : ErrorPanel(
                  message:
                      sync.error?.message ??
                      'Rencana alokasi belum tersedia dari server. Coba lagi '
                          'nanti.',
                  onRetry: () =>
                      unawaited(ref.read(syncProvider.notifier).sync()),
                )
        else if (plan == null)
          EmptyPanel(
            icon: Icons.call_split_rounded,
            text: allocation.periods == 0
                ? 'Belum bisa dihitung. ARTA butuh satu periode yang sudah '
                      'berakhir, dengan pemasukan dan pengeluaran yang tercatat.'
                : 'Belum bisa dihitung, karena belum ada pemasukan yang '
                      'tercatat.',
            action: Pressable(
              child: FilledButton(
                onPressed: () => showRecordForm(context),
                child: const Text('Catat transaksi'),
              ),
            ),
          )
        else
          PanelColumns(
            children: [
              _Shares(allocation, plan),
              if (plan.fromSavings.isNotEmpty)
                PanelGroup(
                  'Pembagian tabungan',
                  children: [
                    PanelRow(
                      leading: const IconTile(Icons.stairs_rounded),
                      title: 'Tangga ${plan.step.number} menentukan urutannya',
                      subtitle: plan.step.label,
                      onTap: () => context.go('/wawasan/7-tangga'),
                    ),
                    for (final line in plan.fromSavings) _Line(line),
                  ],
                ),
              if (plan.fromWants.any((l) => l.kind == AllocationKind.goal))
                PanelGroup(
                  'Pembagian keinginan',
                  children: [
                    for (final line in plan.fromWants)
                      _Line(line, fromWants: true),
                  ],
                ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Text(
            'Saran ini untuk satu periode penuh dan dihitung ulang dari catatan '
            'terbaru. Uang yang sudah Anda pindahkan tidak dikurangkan. Anda '
            'bebas mengabaikannya. ARTA bukan nasihat keuangan atau investasi.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: artaColors.onSurfaceVariant),
            textAlign: prose(context),
          ),
        ),
      ],
    );
  }
}

/// The income and its three parts.
class _Shares extends StatelessWidget {
  const _Shares(this.allocation, this.plan);

  final Allocation allocation;
  final AllocationPlan plan;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final periods = allocation.periods;
    final last = periods == 1 ? 'periode lalu' : '$periods periode terakhir';
    final income = plan.income;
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
                child: Text('Saran periode ini', style: text.titleMedium),
              ),
              Text(
                formatRange(allocation.start, allocation.end),
                style: text.bodySmall?.copyWith(
                  color: artaColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _Share(
            'Pemasukan',
            (amount: income.amount, percent: null),
            [
              switch (income.basis) {
                IncomeBasis.recorded =>
                  'Yang sudah tercatat di periode ini. Rata-rata $last '
                      '${formatRupiah(income.average)}.',
                IncomeBasis.average =>
                  'Rata-rata $last, karena lebih besar dari yang tercatat '
                      'sejauh ini, ${formatRupiah(income.recorded)}.',
              },
            ],
          ),
          _Share('Kebutuhan', plan.needs, [
            switch (plan.needsBasis) {
              NeedsBasis.average => 'Rata-rata $last.',
              NeedsBasis.recurring =>
                'Dari transaksi berulang, karena lebih besar dari rata-rata '
                    '$last, ${formatRupiah(plan.averageNeeds)}.',
            },
            _soFar(allocation.needsSoFar),
          ]),
          _Share('Keinginan', plan.wants, [
            switch (plan.wantsBasis) {
              WantsBasis.share => 'Paling banyak 30% dari pemasukan.',
              WantsBasis.savings =>
                'Yang tersisa setelah kebutuhan dan 20% untuk tabungan.',
              WantsBasis.installments =>
                'Yang tersisa setelah kebutuhan dan cicilan.',
            },
            _soFar(allocation.wantsSoFar),
          ]),
          _Share('Tabungan', plan.savings, [
            'Yang tersisa setelah kebutuhan dan keinginan.',
            _soFar(allocation.savingsSoFar),
          ]),
          if (plan.needsShort > 0)
            _Note(
              Icons.info_outline_rounded,
              'Kebutuhan melebihi pendapatan ${formatRupiah(plan.needsShort)}, '
              'jadi belum ada bagian untuk keinginan dan tabungan.',
            ),
          if (plan.installmentsShort > 0)
            _Note(
              Icons.info_outline_rounded,
              'Cicilan belum tertutup ${formatRupiah(plan.installmentsShort)}.',
            ),
          if (periods < 3)
            _Note(
              Icons.hourglass_empty_rounded,
              'Data belum lengkap: baru $periods dari 3 periode.',
            ),
        ],
      ),
    );
  }

  static String _soFar(int amount) =>
      'Tercatat sejauh ini ${formatRupiah(amount)}.';
}

class _Note extends StatelessWidget {
  const _Note(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: IconLine(icon, text),
  );
}

class _Share extends StatelessWidget {
  const _Share(this.label, this.part, this.reasons);

  final String label;
  final OverviewPart part;
  final List<String> reasons;

  @override
  Widget build(BuildContext context) {
    final figures = [
      formatRupiah(part.amount),
      if (part.percent case final percent?) formatPercent(percent),
    ].join(' · ');
    return ReadAs(
      [label, figures, ...reasons],
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            FactRow(label, figures),
            if (part.percent case final percent?) ShareBar(percent),
            for (final reason in reasons)
              AmountText(
                reason,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: artaColors.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}

/// One thing to put money in, and why.
class _Line extends ConsumerWidget {
  const _Line(this.line, {this.fromWants = false});

  final AllocationLine line;
  final bool fromWants;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRest = line.reason == AllocationReason.remainder;
    final (icon, title) = switch (line.kind) {
      AllocationKind.debt => (
        Icons.credit_score_rounded,
        ref.watch(namesProvider).account(line.accountId),
      ),
      AllocationKind.buffer => (Icons.savings_rounded, 'Dompet cadangan'),
      AllocationKind.emergency => (Icons.shield_rounded, 'Dana darurat'),
      AllocationKind.investment => (
        Icons.trending_up_rounded,
        isRest ? 'Investasi tambahan' : 'Investasi',
      ),
      AllocationKind.goal => (
        Icons.flag_rounded,
        (ref.watch(goalsProvider).value ?? const <Goal>[])
                .where((g) => g.id == line.goalId)
                .firstOrNull
                ?.name ??
            'Tujuan',
      ),
      AllocationKind.free => (
        Icons.all_inbox_rounded,
        fromWants ? 'Keinginan lainnya' : 'Belum ada tujuannya',
      ),
    };
    final amount = formatRupiah(line.amount);
    final reason = _reason();
    return ReadAs(
      [title, amount, reason],
      child: AmountRow(
        leading: IconTile(icon),
        title: title,
        about: reason,
        amount: amount,
      ),
    );
  }

  String _reason() {
    final needed = formatRupiah(line.needed);
    return switch (line.reason) {
      AllocationReason.installment =>
        line.amount < line.needed
            ? 'Cicilan rutin $needed, belum tertutup seluruhnya.'
            : 'Cicilan rutin per periode.',
      AllocationReason.firstStep =>
        'Kurang $needed untuk Rp10 juta pertama di tangga 1.',
      AllocationReason.smallestDebt =>
        'Dilunasi mulai dari sisa terkecil. Butuh $needed di luar cicilan '
            'rutin.',
      AllocationReason.emergencyTarget => 'Kurang $needed dari targetnya.',
      AllocationReason.investFifth => '20% dari pemasukan, yaitu $needed.',
      AllocationReason.goalTarget => 'Kurang $needed dari targetnya.',
      AllocationReason.goalEstimate =>
        'Estimasi $needed per periode sampai tenggatnya.',
      AllocationReason.remainder => switch (line.kind) {
        AllocationKind.investment => 'Sisa tabungan setelah semua di atas.',
        _ when fromWants => 'Sisa bagian keinginan, bebas Anda pakai.',
        _ => 'Sisa tabungan. Buat tujuan baru, atau simpan sebagai cadangan.',
      },
    };
  }
}

/// The shape of the first card, so nothing jumps when the numbers arrive.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat rencana alokasi',
    excludeSemantics: true,
    child: Skeletonizer(
      effect: skeletonEffect(context),
      child: const Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Share(
              'Pemasukan',
              (amount: 5000000, percent: null),
              ['Rata-rata 3 periode terakhir.'],
            ),
            _Share(
              'Kebutuhan',
              (amount: 2500000, percent: 50),
              ['Rata-rata 3 periode terakhir.'],
            ),
            _Share(
              'Tabungan',
              (amount: 1000000, percent: 20),
              ['Yang tersisa setelah kebutuhan dan keinginan.'],
            ),
          ],
        ),
      ),
    ),
  );
}
