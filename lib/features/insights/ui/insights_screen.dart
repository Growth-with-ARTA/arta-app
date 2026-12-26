import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_view_model.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import 'allocation_screen.dart';
import 'benchmark_screen.dart';
import 'compounding_screen.dart';
import 'health_panels.dart';
import 'ladder_screen.dart';
import 'period_insight_screen.dart';

/// What the records say.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ArtaPage(
    title: 'Wawasan',
    amounts: true,
    status: const SyncStatus(),
    onRefresh: ref.read(syncProvider.notifier).sync,
    children: [
      const PanelColumns(
        children: [
          HealthPanels(),
          Panel(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                BenchmarkEntry(),
                LadderEntry(),
                AllocationEntry(),
                CompoundingEntry(),
                PeriodInsightEntry(),
              ],
            ),
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: Text(
          'Indikator ini membaca catatan Anda. ARTA bukan nasihat keuangan '
          'atau investasi.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: artaColors.onSurfaceVariant),
        ),
      ),
    ],
  );
}
