import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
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
import '../../profile/state/me_view_model.dart';
import '../../profile/ui/living_cost.dart';
import '../state/health_view_model.dart';

/// Four indicators, each with what it was worked out from or what is missing.
class HealthPanels extends ConsumerWidget {
  const HealthPanels({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(healthProvider);
    final sync = ref.watch(syncProvider);
    if (health == null) {
      if (sync.busy) return const _Skeleton();
      return ErrorPanel(
        message:
            sync.error?.message ??
            'Indikator belum tersedia dari server. Coba lagi nanti.',
        onRetry: () => unawaited(ref.read(syncProvider.notifier).sync()),
      );
    }
    final h = health;
    final asksCost =
        h.averageNeeds == null && ref.watch(meProvider)?.livingCost == null;
    String partial(int periods) =>
        periods < 3 ? ' Data belum lengkap, baru $periods dari 3 periode.' : '';
    return PanelColumns(
      children: [
        if (h.income == 0 && h.spent == 0)
          _Indicator(
            icon: Icons.savings_rounded,
            label: 'Surplus',
            value: 'Belum ada catatan',
            about:
                'Muncul setelah Anda mencatat pemasukan atau pengeluaran di '
                'periode ${formatRange(h.start, h.end)}.',
          )
        else
          _Indicator(
            icon: Icons.savings_rounded,
            label: 'Surplus',
            value: formatRupiah(h.surplus),
            share: h.surplusPercent,
            about: h.income == 0
                ? 'Belum ada pemasukan yang tercatat di periode '
                      '${formatRange(h.start, h.end)}.'
                : 'Pemasukan ${formatRupiah(h.income)} dikurangi kebutuhan '
                      'dan keinginan ${formatRupiah(h.spent)}, periode '
                      '${formatRange(h.start, h.end)}.',
          ),
        _Indicator(
          icon: Icons.health_and_safety_rounded,
          label: 'Dana darurat',
          value: switch (h.months) {
            final months? =>
              '${NumberFormat('0.#', 'id_ID').format(months)} bulan',
            null => 'Belum bisa dihitung',
          },
          about: switch (h.averageNeeds) {
            final average? =>
              '${formatRupiah(h.saved)} dibanding '
                  '${h.needsSource.label} ${formatRupiah(average)} per periode.'
                  '${h.saved == 0 ? ' Dana darurat dihitung setelah Rp10 juta pertama terisi.' : ''}'
                  '${h.needsSource == NeedsSource.average ? partial(h.periods) : ''}',
            null when asksCost =>
              'Isi biaya hidup sebulan dulu, supaya ARTA tahu dana darurat Anda '
                  'cukup untuk berapa lama.',
            null =>
              'Butuh setidaknya satu periode yang sudah berakhir dan berisi '
                  'catatan kebutuhan.',
          },
          action: asksCost ? ('Isi biaya hidup', showLivingCost) : null,
        ),
        if (h.obligations == 0)
          const _Indicator(
            icon: Icons.event_repeat_rounded,
            label: 'Kewajiban tetap',
            value: 'Belum ada',
            about:
                'Dibaca dari tagihan dan cicilan yang dicatat sebagai '
                'transaksi berulang.',
            action: ('Buka Rencana', _openPlan),
          )
        else
          _Indicator(
            icon: Icons.event_repeat_rounded,
            label: 'Kewajiban tetap',
            value: switch (h.obligationsPercent) {
              final percent? => '$percent% pemasukan',
              null => formatRupiah(h.obligations),
            },
            share: h.obligationsPercent,
            writesShare: false,
            about: switch (h.averageIncome) {
              final income? when h.incomeRecorded =>
                'Tagihan dan cicilan berulang ${formatRupiah(h.obligations)} '
                    'per periode, dari pemasukan periode ini '
                    '${formatRupiah(income)}.',
              final average? =>
                'Tagihan dan cicilan berulang ${formatRupiah(h.obligations)} '
                    'per periode, dari rata-rata pemasukan '
                    '${formatRupiah(average)}.${partial(h.incomePeriods)}',
              null =>
                'Tagihan dan cicilan berulang per periode. Porsinya muncul '
                    'setelah ada periode berakhir yang berisi pemasukan.',
            },
          ),
        if (h.toReconcile > 0)
          _Indicator(
            icon: Icons.fact_check_rounded,
            label: 'Kelengkapan catatan',
            value: 'Cocokkan saldo dulu',
            about:
                '${h.toReconcile} dompet belum dicocokkan di periode ini, jadi '
                'kelengkapannya belum diketahui.',
            action: ('Buka Dompet', (context) => context.go('/dompet')),
          )
        else
          _Indicator(
            icon: Icons.fact_check_rounded,
            label: 'Kelengkapan catatan',
            value: switch (h.completeness) {
              final percent? => '$percent% tercatat',
              null => 'Belum ada pengeluaran',
            },
            share: h.completeness,
            writesShare: false,
            about: switch (h.completeness) {
              null => 'Muncul setelah ada pengeluaran di periode ini.',
              _ when h.adjusted == 0 =>
                'Tidak ada selisih saat saldo dicocokkan.',
              _ =>
                'Selisih ${formatRupiah(h.adjusted)} ditemukan saat saldo '
                    'dicocokkan.',
            },
          ),
      ],
    );
  }
}

class _Indicator extends StatelessWidget {
  const _Indicator({
    required this.icon,
    required this.label,
    required this.value,
    required this.about,
    this.share,
    this.writesShare = true,
    this.action,
  });

  final IconData icon;
  final String label;
  final String value;

  /// What it is based on, or what is missing.
  final String about;

  /// Drawn as a bar, and written behind the value unless that says it already.
  final int? share;
  final bool writesShare;
  final (String label, void Function(BuildContext) open)? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final percent = share;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          MergeSemantics(
            child: Row(
              spacing: 14,
              children: [
                IconTile(icon),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        label,
                        style: text.labelMedium?.copyWith(
                          color: artaColors.onSurfaceVariant,
                        ),
                      ),
                      AmountText(
                        percent == null || !writesShare
                            ? value
                            : '$value · ${formatPercent(percent)}',
                        style: text.titleLarge,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (percent != null) ShareBar(percent),
          AmountText(
            about,
            style: text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant),
          ),
          if (action case (final label, final open)?)
            Pressable(
              child: FilledButton(
                style: quietButton,
                onPressed: () => open(context),
                child: Text(label),
              ),
            ),
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat indikator',
    excludeSemantics: true,
    child: Skeletonizer(
      effect: skeletonEffect(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          for (final label in ['Surplus', 'Dana darurat', 'Kewajiban tetap'])
            _Indicator(
              icon: Icons.savings_rounded,
              label: label,
              value: 'Rp1.000.000',
              about: 'Dihitung dari catatan di periode ini.',
            ),
        ],
      ),
    ),
  );
}

void _openPlan(BuildContext context) => context.go('/rencana');
