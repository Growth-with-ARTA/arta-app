import 'dart:async';
import 'dart:math';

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
import '../../accounts/data/account.dart';
import '../../accounts/ui/account_form.dart';
import '../../categories/state/categories_view_model.dart';
import '../../overview/data/overview.dart';
import '../../payday/state/late_salary.dart';
import '../../payday/state/payday_view_model.dart';
import '../../payday/ui/late_salary_sheet.dart';
import '../../plan/data/goal.dart';
import '../../plan/state/goals_view_model.dart';
import '../../profile/state/me_view_model.dart';
import '../../profile/ui/living_cost.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../../transactions/ui/record_form.dart';
import '../state/allocation_view_model.dart';
import '../state/health_view_model.dart';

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
    // What can be moved is about today.
    final hasNow =
        plan?.movable != null && ref.watch(currentAllocationProvider) != null;
    final hasSavings = plan?.fromSavings.isNotEmpty ?? false;
    final hasWants =
        plan?.fromWants.any((l) => l.kind == AllocationKind.goal) ?? false;
    return ArtaPage(
      title: 'Rencana alokasi',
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
          const _NoPlan()
        else
          PanelColumns(
            // What to do and where it goes, beside the plan of the period.
            two: [if (hasNow) 0, 1, if (hasSavings) 0, if (hasWants) 1],
            children: [
              if (hasNow) _Now(allocation, plan),
              _Plan(allocation, plan),
              if (hasSavings)
                PanelGroup(
                  'Pembagian utang dan tabungan',
                  children: [
                    for (final line in plan.fromSavings)
                      _Line(line, start: allocation.start),
                    PanelRow(
                      leading: const IconTile(Icons.stairs_rounded),
                      title: 'Tangga ${plan.step.number} menentukan urutannya',
                      subtitle: plan.fromSavings.any((l) => l.bill)
                          ? 'Tagihan ${_span(allocation)} selalu didahulukan'
                          : plan.step.label,
                      onTap: () => context.go('/wawasan/7-tangga'),
                    ),
                  ],
                ),
              if (hasWants)
                PanelGroup(
                  'Pembagian keinginan',
                  children: [
                    for (final line in plan.fromWants)
                      _Line(line, start: allocation.start, fromWants: true),
                  ],
                ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Text(
            'Saran untuk satu periode, dihitung ulang dari catatan terbaru. Anda '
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

String _span(Allocation a) =>
    monthOf(a.start) == null ? 'periode ini' : 'bulan ini';

/// What is missing for a plan, and the way to fill that in.
class _NoPlan extends ConsumerWidget {
  const _NoPlan();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final hasIncome =
        (ref.watch(transactionsProvider).value ?? const <Transaction>[]).any(
          (t) => t.type == TransactionType.income,
        );
    final needsKnown =
        ref.watch(healthProvider)?.averageNeeds != null ||
        ref.watch(meProvider)?.livingCost != null;
    final sync = ref.watch(syncProvider);
    if (hasIncome && needsKnown) {
      // What was just filled in is there, and the plan still on its way.
      if (sync.busy) return const _Skeleton();
      if (sync.error case final error?) {
        return ErrorPanel(
          message: error.message,
          onRetry: () => unawaited(ref.read(syncProvider.notifier).sync()),
        );
      }
    }
    if (!hasIncome || needsKnown) {
      return EmptyPanel(
        icon: Icons.call_split_rounded,
        text: hasIncome
            ? 'Belum bisa dihitung, karena belum ada pemasukan di periode ini '
                  'atau sebelumnya.'
            : 'Belum bisa dihitung, karena belum ada pemasukan yang tercatat.',
        action: Pressable(
          child: FilledButton(
            onPressed: () =>
                showRecordForm(context, type: TransactionType.income),
            child: const Text('Catat pemasukan'),
          ),
        ),
      );
    }
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Berapa biaya hidup Anda sebulan?',
              style: text.headlineSmall,
            ),
          ),
          Text(
            'Catatan Anda belum mencakup satu periode penuh, jadi ARTA belum '
            'tahu kebutuhan Anda. Perkiraan sudah cukup, dan rencananya '
            'langsung muncul.',
            style: text.bodyMedium?.copyWith(
              color: artaColors.onSurfaceVariant,
            ),
            textAlign: prose(context),
          ),
          const LivingCostForm(label: 'Simpan dan lihat rencana'),
        ],
      ),
    );
  }
}

/// How much can be moved today, and the one thing to do with it first.
class _Now extends ConsumerWidget {
  const _Now(this.allocation, this.plan);

  final Allocation allocation;
  final AllocationPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant);
    final payday = ref.watch(paydayProvider(null));
    final next = allocation.end.add(const Duration(days: 1));
    if (plan.isDone) {
      final paid = plan.fromSavings
          .where((l) => l.bill && l.paid >= l.needed)
          .firstOrNull;
      return Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Row(
              spacing: 10,
              children: [
                Icon(Icons.check_circle_rounded, color: artaColors.tertiary),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Bagian ${_span(allocation)} sudah beres',
                      style: text.titleLarge,
                    ),
                  ),
                ),
              ],
            ),
            AmountText(
              [
                if (paid != null)
                  '${ref.watch(namesProvider).account(paid.accountId)} lunas '
                      '${formatRupiah(paid.paid)}.',
                'Tidak ada lagi yang perlu dipindahkan sampai '
                    '${monthOf(next) ?? formatDayMonth(next)}.',
              ].join(' '),
              style: quiet,
            ),
          ],
        ),
      );
    }
    final waits = plan.waitsForSalary;
    final action = waits
        ? (
            'Catat gaji',
            () => showRecordForm(context, type: TransactionType.income),
          )
        : _action(context, payday);
    final me = ref.watch(meProvider);
    final early = !waits || me == null
        ? null
        : LateSalary.before(
            allocation.start,
            me: me,
            categories: ref.watch(categoriesProvider).value ?? const [],
            recorded: ref.watch(transactionsProvider).value ?? const [],
          );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (waits)
            const Align(
              alignment: Alignment.centerLeft,
              child: InfoChip(
                icon: Icons.hourglass_empty_rounded,
                label: 'Perkiraan, menunggu gaji',
              ),
            ),
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 2,
              children: [
                Text('Bisa dipindahkan sekarang', style: quiet),
                AmountText(
                  formatRupiah(plan.movable!.suggested),
                  style: text.displaySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          AmountText(_sentence(payday), style: text.bodyMedium),
          if (action case (final label, final onPressed)?)
            Pressable(
              child: FilledButton(onPressed: onPressed, child: Text(label)),
            ),
          // Recording it again would count it twice.
          if (early case (final income, final late)?)
            Pressable(
              child: FilledButton(
                style: quietButton,
                onPressed: () => showLateSalary(
                  context,
                  late,
                  id: income.id,
                  amount: income.amount,
                  next: true,
                ),
                child: Text('Pakai gaji ${formatDayMonth(income.occurredAt)}'),
              ),
            ),
          if (action != null && !waits && payday.to != null)
            IconLine(
              Icons.account_balance_rounded,
              payday.isBill
                  ? 'ARTA hanya mencatat. Bayarnya tetap di aplikasi '
                        'paylater atau bank Anda.'
                  : 'ARTA hanya mencatat. Pindahkan uangnya lewat aplikasi '
                        'bank Anda.',
            ),
        ],
      ),
    );
  }

  String _sentence(Payday payday) {
    final suggested = plan.movable!.suggested;
    final span = _span(allocation);
    if (plan.waitsForSalary) {
      final pay = switch (monthOf(allocation.start)) {
        final month? => 'gaji $month',
        null => 'gaji periode ini',
      };
      return '${suggested == 0 ? 'Belum ada yang longgar.' : 'Baru sebanyak ini yang longgar.'} '
          'Rencana penuhnya menunggu $pay.';
    }
    if (plan.savings.amount == 0) {
      return 'Belum ada bagian untuk utang dan tabungan $span.';
    }
    final line = payday.line;
    if (suggested == 0 && plan.movable!.available > 0 && line != null) {
      return 'Bagian utang dan tabungan $span sudah terpakai, sedangkan tagihan '
          '${payday.to?.name ?? 'utang'} masih ${formatRupiah(line.left)}.';
    }
    if (suggested == 0) {
      return 'Uang harian Anda terpakai untuk kebutuhan yang belum terjadi '
          '$span. Belum ada yang perlu dipindahkan.';
    }
    if (line == null) {
      return 'Bagikan sesuai pembagian utang dan tabungan $span.';
    }
    // The sum above is for more than this first thing.
    final amount = payday.amount < suggested
        ? ' ${formatRupiah(payday.amount)}'
        : '';
    final name = payday.to?.name ?? 'utang ini';
    final needed = formatRupiah(line.needed);
    final first = switch (line.kind) {
      AllocationKind.debt when line.needed - line.paid > payday.amount =>
        'Bayar sebagian $name$amount dulu. Sisanya '
            '${formatRupiah(line.needed - line.paid - payday.amount)}'
            '${payday.rest > 0 ? ', menunggu uang harian cukup' : ''}.',
      AllocationKind.debt =>
        'Lunasi $name$amount dulu. Uang harian Anda cukup, setelah disisihkan '
            'untuk kebutuhan $span.',
      AllocationKind.emergency =>
        'Sisihkan$amount ke dompet dana darurat. Kurang $needed dari '
            'targetnya.',
      AllocationKind.investment =>
        'Sisihkan$amount ke dompet investasi, sesuai tangga '
            '${plan.step.number}.',
      _ when line.reason == AllocationReason.firstStep =>
        'Sisihkan$amount ke dompet cadangan. Kurang $needed untuk Rp10 juta '
            'pertama di tangga 1.',
      _ => 'Sisihkan$amount ke dompet cadangan.',
    };
    return amount.isEmpty
        ? first
        : '$first Selebihnya mengikuti pembagian utang dan tabungan.';
  }

  (String, VoidCallback)? _action(BuildContext context, Payday payday) {
    final line = payday.line;
    // A bill stays due when the savings went somewhere else.
    final amount = line != null && line.bill && plan.movable!.suggested == 0
        ? min(line.left, plan.movable!.available)
        : payday.amount;
    if (line == null || amount == 0) return null;
    final to = payday.to;
    final purpose = switch (payday.role) {
      AccountRole.emergency => 'dana darurat',
      AccountRole.investment => 'investasi',
      _ => 'cadangan',
    };
    if (to == null) {
      return payday.role == AccountRole.debt
          ? null
          : (
              'Buat dompet $purpose',
              () => showAccountForm(context, null, payday.role),
            );
    }
    return (
      to.isDebt ? 'Catat pembayaran ${to.name}' : 'Sisihkan ke $purpose',
      () => showRecordForm(
        context,
        type: TransactionType.transfer,
        toAccountId: to.id,
        amount: amount,
      ),
    );
  }
}

/// The colours of the three parts, in the bar and beside their names.
const _needs = Color(0xFFFFFFFF);
const _wants = Color(0xFF8E8E93);
const _savings = Color(0xFF2C2C2E);

/// The income of the period and its three parts.
class _Plan extends StatelessWidget {
  const _Plan(this.allocation, this.plan);

  final Allocation allocation;
  final AllocationPlan plan;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    final income = plan.income;
    final month = monthOf(allocation.start);
    final behind = plan.periodsBehind(allocation);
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
                child: Text(
                  month == null ? 'Rencana periode ini' : 'Rencana $month',
                  style: text.titleMedium,
                ),
              ),
              Text(formatRange(allocation.start, allocation.end), style: quiet),
            ],
          ),
          const SizedBox(height: 8),
          _Share(
            'Pemasukan',
            (amount: income.amount, percent: null),
            switch ((income.basis, income.arrived)) {
              (IncomeBasis.recorded, true) => 'Gaji sudah masuk',
              (IncomeBasis.recorded, _) => 'Yang sudah tercatat',
              (IncomeBasis.average, false) =>
                'Rata-rata periode lalu, karena gaji belum masuk',
              (IncomeBasis.average, _) =>
                'Rata-rata periode lalu, karena lebih besar dari yang tercatat',
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: _Stack([
              (_needs, plan.needs.amount),
              (_wants, plan.wants.amount),
              (_savings, plan.savings.amount),
            ]),
          ),
          _Share(
            'Kebutuhan',
            plan.needs,
            'Sudah tercatat ${formatRupiah(allocation.needsSoFar)}',
            color: _needs,
          ),
          _Share(
            'Keinginan, paling banyak',
            plan.wants,
            'Sudah terpakai ${formatRupiah(allocation.wantsSoFar)}',
            color: _wants,
          ),
          _Share(
            'Utang dan tabungan',
            plan.savings,
            'Sudah tercatat ${formatRupiah(allocation.savingsSoFar)}',
            color: _savings,
          ),
          if (plan.needsShort > 0)
            _Note(
              Icons.info_outline_rounded,
              'Kebutuhan melebihi pendapatan ${formatRupiah(plan.needsShort)}, '
              'jadi belum ada bagian untuk keinginan dan tabungan.',
            ),
          if (plan.installmentsShort > 0)
            _Note(
              Icons.info_outline_rounded,
              'Cicilan dan tagihan belum tertutup '
              '${formatRupiah(plan.installmentsShort)}.',
            ),
          if (behind < 3)
            _Note(
              Icons.hourglass_empty_rounded,
              'Data belum lengkap, baru $behind dari 3 periode.',
            ),
          const SizedBox(height: 4),
          Fold(
            'Dari mana angka ini',
            children: [
              if (income.average > 0) ...[
                FactRow('Pemasukan rata-rata', formatRupiah(income.average)),
                FactRow('Pemasukan tercatat', formatRupiah(income.recorded)),
              ],
              if (plan.needsSource == NeedsSource.livingCost)
                FactRow(
                  'Biaya hidup sebulan',
                  formatRupiah(plan.livingCost ?? 0),
                ),
              if (plan.needsSource == NeedsSource.average)
                FactRow('Kebutuhan rata-rata', formatRupiah(plan.averageNeeds))
              else
                FactRow('Tagihan berulang', formatRupiah(plan.recurringNeeds)),
              for (final line in [_needsFrom, _wantsFrom])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: AmountText(line, style: quiet),
                ),
              const SizedBox(height: 8),
              Pressable(
                child: FilledButton(
                  style: quietButton,
                  onPressed: () => showLivingCost(context),
                  child: Text(
                    plan.livingCost == null
                        ? 'Isi biaya hidup'
                        : 'Ubah biaya hidup',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String get _needsFrom => switch (plan.needsSource) {
    NeedsSource.livingCost =>
      'Kebutuhan adalah jumlah keduanya, ${formatRupiah(plan.needs.amount)}.',
    NeedsSource.recurring when plan.averageNeeds == 0 =>
      'Kebutuhan adalah jumlah tagihan berulang Anda.',
    NeedsSource.recurring =>
      'Kebutuhan adalah jumlah tagihan berulang Anda, karena lebih besar dari '
          'rata-rata catatan, ${formatRupiah(plan.averageNeeds)}.',
    NeedsSource.average => [
      switch (plan.needsPeriods) {
        final n? => 'Kebutuhan adalah rata-rata $n periode yang dicatat penuh.',
        null =>
          'Kebutuhan adalah rata-rata ${allocation.periods} periode lalu.',
      },
      if (plan.livingCost != null)
        'Biaya hidup yang Anda isi lebih kecil, jadi tidak dipakai.',
    ].join(' '),
  };

  String get _wantsFrom => switch (plan.wantsBasis) {
    WantsBasis.share => 'Keinginan paling banyak 30% dari pemasukan.',
    WantsBasis.savings =>
      'Keinginan adalah sisa setelah kebutuhan dan 20% untuk tabungan, paling '
          'banyak 30% dari pemasukan.',
    WantsBasis.installments =>
      'Keinginan adalah sisa setelah kebutuhan, cicilan, dan tagihan, paling '
          'banyak 30% dari pemasukan.',
  };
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

/// How the income divides; the numbers are written below it.
class _Stack extends StatelessWidget {
  const _Stack(this.parts);

  final List<(Color, int)> parts;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      spacing: 2,
      children: [
        for (final (color, amount) in parts)
          if (amount > 0)
            Expanded(
              // By the thousand: the web has no larger flex.
              flex: max(1, amount ~/ 1000),
              child: Container(
                height: 12,
                decoration: BoxDecoration(
                  color: color,
                  border: Border.all(color: _edge(color)),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
      ],
    ),
  );
}

/// The dark one would be lost on a dark card.
Color _edge(Color color) =>
    color == _savings ? Colors.white.withValues(alpha: 0.45) : color;

class _Share extends StatelessWidget {
  const _Share(this.label, this.part, this.about, {this.color});

  final String label;
  final OverviewPart part;
  final String about;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    final amount = formatRupiah(part.amount);
    final percent = part.percent == null ? null : formatPercent(part.percent!);
    final large = MediaQuery.textScalerOf(context).scale(10) > 14;
    final figures = Column(
      crossAxisAlignment: large
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        AmountText(
          amount,
          style: text.titleMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (percent != null) Text(percent, style: quiet),
      ],
    );
    return ReadAs(
      [label, amount, ?percent, about],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            if (color case final color?)
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: _edge(color)),
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: text.bodyLarge),
                  AmountText(about, style: quiet),
                  if (large) figures,
                ],
              ),
            ),
            if (!large) figures,
          ],
        ),
      ),
    );
  }
}

/// One thing to put money in, and why.
class _Line extends ConsumerWidget {
  const _Line(this.line, {required this.start, this.fromWants = false});

  final AllocationLine line;

  /// Of the period, which is when a bill was counted.
  final DateTime start;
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
        leading: line.bill && line.paid >= line.needed
            ? IconTile(Icons.check_rounded, color: artaColors.tertiary)
            : IconTile(icon),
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
      AllocationReason.smallestDebt when line.bill => [
        if (line.paid >= line.needed)
          'Sudah lunas.'
        else ...[
          switch (monthOf(start)) {
            final month? => 'Tagihan sejak awal $month.',
            null => 'Tagihan sejak ${formatDayMonth(start)}.',
          },
          if (line.paid > 0) 'Sudah dibayar ${formatRupiah(line.paid)}.',
          if (line.amount < line.needed)
            'Seluruhnya $needed, belum tertutup rencana ini.',
        ],
        'Belanja baru masuk tagihan berikutnya.',
      ].join(' '),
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
            _Share('Pemasukan', (
              amount: 5000000,
              percent: null,
            ), 'Rata-rata periode lalu'),
            _Share('Kebutuhan', (
              amount: 2500000,
              percent: 50,
            ), 'Sudah tercatat Rp500.000'),
            _Share('Utang dan tabungan', (
              amount: 1000000,
              percent: 20,
            ), 'Sudah tercatat Rp500.000'),
          ],
        ),
      ),
    ),
  );
}
