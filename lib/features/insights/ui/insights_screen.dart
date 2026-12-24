import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/adaptive_shell.dart';
import '../../../app/coming_soon.dart';
import '../../../app/sync_widgets.dart';
import '../../../app/theme.dart';
import '../../../core/sync/sync_view_model.dart';
import 'health_panels.dart';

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
          Icons.pie_chart_rounded,
          '50/30/20',
          'Kebutuhan, keinginan, dan tabungan di samping pembandingnya',
        ),
        (
          Icons.stairs_rounded,
          '7 Tangga',
          'Posisi Anda dan langkah berikutnya',
        ),
        (
          Icons.call_split_rounded,
          'Rencana alokasi',
          'Saran pembagian uang, dengan alasannya',
        ),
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
