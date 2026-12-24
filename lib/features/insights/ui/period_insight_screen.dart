import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../auth/ui/auth_widgets.dart';
import '../../chat/ui/chat_screen.dart';
import '../../profile/state/me_view_model.dart';
import '../data/period_insight.dart';
import '../state/period_insight_view_model.dart';

const _path = '/wawasan/insight';

/// The way in, on Wawasan.
class PeriodInsightEntry extends StatelessWidget {
  const PeriodInsightEntry({super.key});

  @override
  Widget build(BuildContext context) => PanelRow(
    leading: const IconTile(Icons.auto_awesome_rounded),
    title: 'Insight periode',
    subtitle: 'Penjelasan AI tentang periode yang sudah berakhir',
    onTap: () => context.go(_path),
  );
}

/// The periods that ended, to choose one.
class PeriodInsightsScreen extends ConsumerWidget {
  const PeriodInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agreed = ref.watch(meProvider.select((me) => me?.aiEnabled ?? false));
    final periods = ref.watch(periodInsightsProvider);
    return ArtaPage(
      title: 'Insight periode',
      backTo: '/wawasan',
      status: const IconLine(Icons.info_outline_rounded, aiCaveat),
      onRefresh: () => ref.refresh(periodInsightsProvider.future),
      children: [
        if (!agreed) const _NeedsConsent(),
        if (periods.value case final items?)
          if (items.isEmpty)
            const EmptyPanel(
              icon: Icons.auto_awesome_rounded,
              text:
                  'Belum ada periode yang berakhir dengan catatan. Insight '
                  'pertama bisa dibuat setelah periode ini selesai.',
            )
          else
            PanelGroup(
              'Periode yang sudah berakhir',
              children: [for (final item in items) _PeriodRow(item)],
            )
        else
          _Waiting(periods),
      ],
    );
  }
}

class _PeriodRow extends StatelessWidget {
  const _PeriodRow(this.item);

  final PeriodInsight item;

  @override
  Widget build(BuildContext context) => PanelRow(
    leading: IconTile(
      Icons.auto_awesome_rounded,
      color: item.insight == null ? artaColors.onSurfaceVariant : null,
    ),
    title: formatRange(item.start, item.end),
    subtitle: switch (item.insight) {
      null => 'Belum ada insight',
      Insight(outdated: true) => 'Catatannya berubah sejak insight dibuat',
      Insight(:final findings) => findings.first.text,
    },
    onTap: () => context.go('$_path/${item.key}'),
  );
}

/// What AI wrote about one period, or the button to have it written.
class PeriodInsightScreen extends ConsumerWidget {
  const PeriodInsightScreen(this.period, {super.key});

  /// The first day of the period, "2026-11-25".
  final String period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agreed = ref.watch(meProvider.select((me) => me?.aiEnabled ?? false));
    final periods = ref.watch(periodInsightsProvider);
    final item = periods.value?.where((p) => p.key == period).firstOrNull;
    final insight = item?.insight;
    return ArtaPage(
      eyebrow: item == null ? null : formatRange(item.start, item.end),
      title: 'Insight periode',
      backTo: _path,
      status: const IconLine(Icons.info_outline_rounded, aiCaveat),
      onRefresh: () => ref.refresh(periodInsightsProvider.future),
      children: [
        if (periods.value == null)
          _Waiting(periods)
        else if (item == null)
          const EmptyPanel(
            icon: Icons.auto_awesome_rounded,
            text: 'Tidak ada catatan yang bisa dijelaskan di periode ini.',
          )
        else ...[
          if (insight == null || insight.outdated)
            agreed
                ? _Write(period, again: insight != null)
                : const _NeedsConsent(),
          if (insight != null) ..._parts(context, insight),
        ],
      ],
    );
  }

  List<Widget> _parts(BuildContext context, Insight insight) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    return [
      _Part('Temuan', [
        for (final finding in insight.findings)
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                Text(finding.text, style: text.bodyLarge),
                Text(
                  'Data ARTA: ${finding.name}, ${finding.figure}',
                  style: quiet,
                ),
              ],
            ),
          ),
      ]),
      _Part('Penafsiran', [Text(insight.interpretation)]),
      _Part('Saran', [for (final line in insight.suggestions) Text(line)]),
      _Part('Batasan', [for (final line in insight.limits) Text(line)]),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: Text(
          'Ditulis AI pada ${formatDate(insight.createdAt)}, '
          '${formatTime(insight.createdAt)}. Angka di temuan sudah dicocokkan '
          'dengan data ARTA.',
          style: quiet,
        ),
      ),
    ];
  }
}

class _Part extends StatelessWidget {
  const _Part(this.label, this.children);

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [GroupLabel(label), ...children],
    ),
  );
}

class _Write extends ConsumerWidget {
  const _Write(this.period, {required this.again});

  final String period;
  final bool again;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:busy, :error) = ref.watch(insightWriterProvider(period));
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text(
            busy
                ? 'AI sedang menulis, paling lama satu setengah menit. Anda '
                      'boleh membuka layar lain.'
                : again
                ? 'Catatan yang dipakai insight ini sudah berubah, jadi '
                      'isinya mungkin tidak cocok lagi.'
                : 'Belum ada insight untuk periode ini. ARTA mengirim angka '
                      'dan nama kategori periodenya ke AI, tanpa catatan dan '
                      'nama merchant.',
            style: TextStyle(color: artaColors.onSurfaceVariant),
          ),
          if (error != null) ErrorLine(error.message),
          AuthSubmit(
            label: again ? 'Buat ulang insight' : 'Buat insight',
            busy: busy,
            onPressed: () => unawaited(
              ref.read(insightWriterProvider(period).notifier).write(),
            ),
          ),
        ],
      ),
    );
  }
}

class _NeedsConsent extends StatelessWidget {
  const _NeedsConsent();

  @override
  Widget build(BuildContext context) => EmptyPanel(
    icon: Icons.lock_rounded,
    text:
        'Insight ditulis AI, jadi ARTA butuh persetujuan Anda dulu. Insight '
        'yang sudah ada tetap bisa dibaca.',
    action: FilledButton(
      onPressed: () => context.go('/akun/ai'),
      child: const Text('Lihat persetujuan AI'),
    ),
  );
}

/// Loading, or why there is nothing.
class _Waiting extends ConsumerWidget {
  const _Waiting(this.periods);

  final AsyncValue<List<PeriodInsight>> periods;

  @override
  Widget build(BuildContext context, WidgetRef ref) => periods.isLoading
      ? const ListSkeleton()
      : ErrorPanel(
          message: switch (periods.error) {
            ApiException(:final message) => message,
            _ => 'Terjadi kesalahan. Coba lagi.',
          },
          onRetry: () => ref.invalidate(periodInsightsProvider),
        );
}
