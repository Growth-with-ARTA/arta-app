import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_view_model.dart';
import '../../../shared/coming_soon.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import 'allocation_screen.dart';
import 'benchmark_screen.dart';
import 'health_panels.dart';
import 'ladder_screen.dart';

/// What the records say.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ArtaPage(
    title: 'Wawasan',
    status: const SyncStatus(),
    onRefresh: ref.read(syncProvider.notifier).sync,
    children: [
      const HealthPanels(),
      const Panel(
        padding: EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [BenchmarkEntry(), LadderEntry(), AllocationEntry()],
        ),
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
      const ComingSoon([
        (
          Icons.show_chart_rounded,
          'Simulator compounding',
          'Setoran rutin yang tumbuh bertahun-tahun',
        ),
        (
          Icons.auto_awesome_rounded,
          'Insight AI',
          'Penjelasan tentang perubahan yang menonjol',
        ),
      ]),
    ],
  );
}
