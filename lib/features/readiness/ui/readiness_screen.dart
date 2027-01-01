import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/sync/sync_view_model.dart';
import '../../../shared/display.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../accounts/ui/account_form.dart';
import '../../plan/ui/emergency_form.dart';
import '../../plan/ui/goal_form.dart';
import '../../profile/state/me_view_model.dart';
import '../../profile/ui/living_cost.dart';
import '../../profile/ui/profile_sheet.dart';
import '../../profile/ui/situation_fields.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/ui/record_form.dart';
import '../state/readiness_view_model.dart';

/// The way in, on Akun.
class ReadinessEntry extends ConsumerWidget {
  const ReadinessEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(readinessProvider);
    if (all == null) return const SizedBox.shrink();
    final missing = all.values.where((v) => v == null).length;
    return PanelRow(
      leading: const IconTile(Icons.rocket_launch_rounded),
      title: 'ARTA Maxxing',
      subtitle: missing == 0
          ? 'Semua data penting sudah terisi'
          : '$missing data penting belum terisi',
      onTap: () => context.go('/akun/maxxing'),
    );
  }
}

/// What ARTA knows and what it still misses, each with the reason to tell.
class ReadinessScreen extends ConsumerWidget {
  const ReadinessScreen({super.key});

  static IconData _icon(Readiness item) => switch (item) {
    Readiness.wallet => Icons.account_balance_wallet_rounded,
    Readiness.income => Icons.payments_rounded,
    Readiness.living => Icons.shopping_basket_rounded,
    Readiness.family => Icons.family_restroom_rounded,
    Readiness.dependants => Icons.diversity_1_rounded,
    Readiness.employment => Icons.work_rounded,
    Readiness.emergency => Icons.health_and_safety_rounded,
    Readiness.wish => Icons.flag_rounded,
    Readiness.born => Icons.cake_rounded,
  };

  /// Opens the form that already asks for it.
  void _open(BuildContext context, WidgetRef ref, Readiness item, bool filled) {
    final me = ref.read(meProvider)!;
    switch (item) {
      case Readiness.wallet:
        filled ? context.go('/dompet') : showAccountForm(context);
      case Readiness.income:
        showRecurringForm(
          context,
          edit: ref.read(salaryProvider),
          type: TransactionType.income,
        );
      case Readiness.living:
        showLivingCost(context);
      case Readiness.family || Readiness.dependants || Readiness.employment:
        showArtaSheet<void>(context, (_) => SituationSheet(me));
      case Readiness.emergency:
        showEmergencyForm(context, ref.read(emergencyGoalProvider));
      case Readiness.wish:
        filled ? context.go('/rencana') : showGoalForm(context);
      case Readiness.born:
        showArtaSheet<void>(context, (_) => ProfileSheet(me));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant);
    final all = ref.watch(readinessProvider);
    final sync = ref.watch(syncProvider);
    List<Widget> rows({required bool filled}) => [
      for (final MapEntry(key: item, :value) in (all ?? const {}).entries)
        if ((value != null) == filled)
          PanelRow(
            key: ValueKey(item),
            leading: IconTile(
              filled ? Icons.check_rounded : _icon(item),
              color: filled ? artaColors.tertiary : null,
            ),
            title: item.title,
            subtitle: value ?? item.reason,
            onTap: () => _open(context, ref, item, filled),
          ),
    ];
    final missing = rows(filled: false);
    final known = rows(filled: true);
    return ArtaPage(
      title: 'ARTA Maxxing',
      backTo: '/akun',
      status: const SyncStatus(),
      onRefresh: ref.read(syncProvider.notifier).sync,
      children: [
        if (all == null)
          sync.busy
              ? const EmptyPanel(
                  icon: Icons.cloud_download_rounded,
                  text: 'Mengambil data Anda.',
                )
              : ErrorPanel(
                  message:
                      sync.error?.message ?? 'Data Anda belum bisa diambil.',
                  onRetry: () =>
                      unawaited(ref.read(syncProvider.notifier).sync()),
                )
        else ...[
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Text(
                  '${known.length} dari ${all.length} terisi',
                  style: text.headlineSmall,
                ),
                ShareBar(known.length * 100 ~/ all.length),
                Text(
                  missing.isEmpty
                      ? 'ARTA sudah punya semua yang dibutuhkannya. Ubah bila '
                            'keadaan Anda berubah.'
                      : 'Makin lengkap, makin sesuai hitungan dan saran ARTA '
                            'dengan keadaan Anda. Isi yang Anda mau saja; '
                            'semuanya opsional.',
                  style: quiet,
                ),
              ],
            ),
          ),
          PanelColumns(
            children: [
              if (missing.isNotEmpty)
                PanelGroup('Belum terisi', children: missing),
              if (known.isNotEmpty) PanelGroup('Sudah terisi', children: known),
            ],
          ),
        ],
      ],
    );
  }
}
