import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../core/format.dart';
import '../core/row_type.dart';
import '../core/sync/local_row.dart';
import '../core/sync/row_actions.dart';
import '../core/sync/sync_view_model.dart';
import 'amount_text.dart';
import 'display.dart';
import 'motion.dart';
import 'surfaces.dart';
import 'theme.dart';

/// Shows [builder] once the rows of [type] are there; until then the shape of a
/// list, or what went wrong.
class WhenReady extends ConsumerWidget {
  const WhenReady({super.key, required this.type, required this.builder});

  final RowType type;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(listPhaseProvider(type))) {
        ListPhase.loading => const ListSkeleton(),
        ListPhase.failed => ErrorPanel(
          message:
              ref.watch(syncProvider).error?.message ??
              'Penyimpanan di perangkat ini tidak bisa dibuka.',
          onRetry: () => unawaited(ref.read(syncProvider.notifier).sync()),
        ),
        ListPhase.ready => builder(context),
      };
}

/// Whether this device and the server agree. A tap syncs, or opens what needs a
/// decision.
class SyncStatus extends ConsumerWidget {
  const SyncStatus({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(syncProvider);
    final at = ref.watch(syncedAtProvider);
    if (at == null) return const SizedBox.shrink(); // WhenReady says it all.
    final problems = ref.watch(problemsProvider);
    final waiting = (ref.watch(unsentProvider).value ?? 0) - problems.length;
    final now = DateTime.now();
    final today =
        at.year == now.year && at.month == now.month && at.day == now.day;
    final updated = 'diperbarui ${today ? formatTime(at) : formatDate(at)}';
    final offline = switch (sync.error?.code) {
      null => null,
      'network' || 'timeout' => 'Tanpa koneksi',
      _ => sync.error!.message,
    };
    final (icon, label, detail, color) = switch (null) {
      _ when problems.isNotEmpty => (
        Icons.error_rounded,
        '${problems.length} perubahan perlu Anda cek',
        'Buka',
        artaColors.secondary,
      ),
      _ when offline != null => (
        Icons.cloud_off_rounded,
        offline,
        waiting > 0 ? '$waiting perubahan menunggu' : updated,
        artaColors.secondary,
      ),
      _ when waiting > 0 => (
        Icons.cloud_upload_rounded,
        'Menunggu sinkron',
        '$waiting perubahan menunggu',
        artaColors.onSurfaceVariant,
      ),
      _ => (
        Icons.cloud_done_rounded,
        'Tersinkron',
        updated,
        artaColors.tertiary,
      ),
    };
    void tap() {
      if (problems.isEmpty) {
        unawaited(ref.read(syncProvider.notifier).sync());
        return;
      }
      final (type, id) = problems.first;
      context.go(switch (type) {
        RowType.account => '/dompet/$id',
        RowType.category => '/akun/kategori',
        RowType.recurring ||
        RowType.budget ||
        RowType.wish ||
        RowType.goal ||
        RowType.goalEntry => '/rencana',
        RowType.transaction => '/transaksi/$id',
      });
    }

    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: artaColors.onSurfaceVariant);
    return Semantics(
      // On its own, or it would become part of the card around it.
      container: true,
      button: true,
      liveRegion: true,
      label: '$label, $detail',
      hint: problems.isEmpty ? 'Sinkronkan sekarang' : 'Buka',
      excludeSemantics: true,
      onTap: tap,
      child: InkWell(
        customBorder: smooth(14),
        onTap: tap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          alignment: Alignment.center,
          decoration: ShapeDecoration(color: chipFill, shape: smooth(14)),
          child: Row(
            spacing: 8,
            children: [
              Icon(icon, size: 16, color: color),
              // What does not fit side by side goes below.
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  children: [
                    Text(label, style: style),
                    Text(detail, style: style),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What a row says about its own sync; nothing when all is well.
String? markLabel(SyncMark mark) => switch (mark) {
  SyncMark.synced => null,
  SyncMark.waiting => 'Menunggu sinkron',
  SyncMark.conflict || SyncMark.rejected => 'Perlu Anda cek',
};

IconData markIcon(SyncMark mark) => switch (mark) {
  SyncMark.synced => Icons.cloud_done_rounded,
  SyncMark.waiting => Icons.cloud_upload_rounded,
  SyncMark.conflict || SyncMark.rejected => Icons.error_rounded,
};

/// A row of a list with an amount on the right, or below when the text is large.
class MoneyRow extends StatelessWidget {
  const MoneyRow({
    super.key,
    required this.row,
    required this.icon,
    required this.title,
    required this.about,
    required this.amount,
    this.amountColor,
    this.below,
    this.selected = false,
    required this.onTap,
  });

  final LocalRow row;
  final IconData icon;
  final String title;
  final String about;
  final String amount;
  final Color? amountColor;

  /// Under the texts, such as a [ShareBar].
  final Widget? below;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: ColoredBox(
      color: Colors.white.withValues(alpha: selected ? 0.10 : 0),
      child: AmountRow(
        leading: IconTile(
          row.mark == SyncMark.synced ? icon : markIcon(row.mark),
          color: row.hasProblem ? artaColors.secondary : null,
        ),
        title: title,
        about: markLabel(row.mark) ?? about,
        amount: amount,
        amountColor: amountColor,
        below: below,
        onTap: onTap,
      ),
    ),
  );
}

/// A [PanelRow] with an amount at its end.
class AmountRow extends StatelessWidget {
  const AmountRow({
    super.key,
    required this.leading,
    required this.title,
    required this.about,
    required this.amount,
    this.amountColor,
    this.below,
    this.onTap,
    this.opensPage = true,
  });

  final Widget leading;
  final String title;
  final String about;
  final String amount;
  final Color? amountColor;
  final Widget? below;
  final VoidCallback? onTap;
  final bool opensPage;

  @override
  Widget build(BuildContext context) {
    // Beside a long name there is no room for a large amount, nor for any on
    // the smallest phones.
    final large =
        MediaQuery.sizeOf(context).width < 340 ||
        MediaQuery.textScalerOf(context).scale(10) > 14;
    final lines = [if (large) amount, if (about.isNotEmpty) about];
    return PanelRow(
      leading: leading,
      title: title,
      subtitle: lines.isEmpty ? null : lines.join('\n'),
      trailing: large
          ? null
          : ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 170),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AmountText(
                  amount,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: amountColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
      below: below,
      onTap: onTap,
      opensPage: opensPage,
    );
  }
}

/// A change the server did not take, with the choice that ends it. Shows
/// nothing for any other row.
class ProblemPanel extends ConsumerWidget {
  const ProblemPanel({
    super.key,
    required this.type,
    required this.row,
    required this.facts,
    this.onDone,
  });

  final RowType type;
  final LocalRow row;

  /// Reads the values of a version, to show only where the two differ.
  final List<(String, String)> Function(LocalRow) facts;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!row.hasProblem) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final actions = ref.read(rowActionsProvider);
    final messenger = ScaffoldMessenger.of(context);
    final conflict = row.mark == SyncMark.conflict;
    final theirs = row.server == null
        ? const <String, String>{}
        : {for (final (label, value) in facts(row.asOnServer)) label: value};

    Future<void> end(Future<void> Function() decide, String done) async {
      await decide();
      onDone?.call();
      showMessage(messenger, done);
    }

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          Row(
            spacing: 14,
            children: [
              IconTile(Icons.error_rounded, color: artaColors.secondary),
              Expanded(
                child: Text(
                  conflict
                      ? 'Data ini juga diubah di perangkat lain. Pilih yang '
                            'ingin Anda simpan.'
                      : 'Perubahan ini belum bisa disimpan. '
                            '${row.message ?? ''}',
                ),
              ),
            ],
          ),
          if (conflict)
            for (final (label, mine) in facts(row))
              if (theirs[label] != mine)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    GroupLabel(label),
                    Text('Di sini: $mine', style: text.bodyMedium),
                    Text(
                      'Di perangkat lain: ${theirs[label] ?? '–'}',
                      style: text.bodyMedium,
                    ),
                  ],
                ),
          if (conflict)
            Pressable(
              child: FilledButton(
                onPressed: () => end(
                  () => actions.insist(type, row),
                  'Perubahan Anda disimpan.',
                ),
                child: const Text('Pakai yang di sini'),
              ),
            ),
          Pressable(
            child: FilledButton(
              style: quietButton,
              onPressed: () => end(
                () => actions.discard(type, row.id),
                'Perubahan di sini dibatalkan.',
              ),
              child: Text(
                conflict
                    ? 'Pakai yang di perangkat lain'
                    : 'Batalkan perubahan',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

PaintingEffect skeletonEffect(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? SolidColorEffect(color: artaColors.surfaceContainerHigh)
    : ShimmerEffect(
        baseColor: artaColors.surfaceContainerHigh,
        highlightColor: artaColors.surfaceContainerHighest,
      );

/// The shape of a list while it loads, so nothing jumps afterwards.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat data',
    excludeSemantics: true,
    child: Skeletonizer(
      effect: skeletonEffect(context),
      child: Panel(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            for (var i = 0; i < 3; i++)
              const PanelRow(
                leading: IconTile(Icons.account_balance_rounded),
                title: 'Nama dompet',
                subtitle: 'Rekening bank',
              ),
          ],
        ),
      ),
    ),
  );
}
