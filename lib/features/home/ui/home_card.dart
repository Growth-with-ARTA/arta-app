import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/format.dart';
import '../../../core/hidden_amounts.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/local_row.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/display.dart';
import '../../../shared/mark.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../overview/data/overview.dart';
import '../../overview/state/overview_view_model.dart';

/// Who, when, how much and how current, on one thick card.
class HomeCard extends ConsumerWidget {
  const HomeCard({
    super.key,
    required this.name,
    required this.greeting,
    required this.hasWallet,
  });

  /// Only its first letter shows.
  final String? name;
  final String greeting;
  final bool hasWallet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final quiet = text.labelMedium?.copyWith(
      color: artaColors.onSurfaceVariant,
    );
    final overview = ref.watch(overviewProvider);
    final sync = ref.watch(syncProvider);
    final phase = ref.watch(listPhaseProvider(RowType.account));
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 14,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      DateFormat(
                        'EEEE, d MMMM',
                        'id_ID',
                      ).format(DateTime.now()),
                      style: quiet,
                    ),
                    Semantics(
                      // On its own, or the amounts would become part of the heading.
                      container: true,
                      header: true,
                      child: Text(greeting, style: text.titleLarge),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Akun',
                // No room around it, or it would miss the edge of the card.
                padding: EdgeInsets.zero,
                onPressed: () => context.go('/akun'),
                icon: Avatar(name ?? '', size: 48),
              ),
            ],
          ),
          if (hasWallet && overview != null)
            _Money(overview, uncounted: ref.watch(unsentProvider).value ?? 0)
          else if (phase == ListPhase.loading ||
              hasWallet && (sync.busy || sync.error == null))
            const _MoneySkeleton(),
          const SyncStatus(),
        ],
      ),
    );
  }
}

class _Money extends StatelessWidget {
  const _Money(this.overview, {required this.uncounted});

  final Overview overview;
  final int uncounted;

  @override
  Widget build(BuildContext context) {
    final total = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Flexible(child: GroupLabel('Total uang')),
            _Eye(),
          ],
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: RollingCount(
            overview.totalMoney,
            format: formatRupiah,
            style: Theme.of(context).textTheme.displaySmall
                ?.copyWith(fontSize: 31),
          ),
        ),
      ],
    );
    final rest = [
      if (overview.totalDebt > 0) ...[
        _Half('Total utang', overview.totalDebt),
        _Half('Posisi bersih', overview.net),
      ],
    ];
    return Padding(
      // The eye brings room of its own.
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // All three in one line where the card is wide.
          if (hasTwoPanes(context))
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: gap,
              children: [
                Expanded(child: total),
                ...rest,
              ],
            )
          else ...[
            total,
            if (rest.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Row(spacing: gap, children: rest),
              ),
          ],
          if (uncounted > 0)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InfoChip(
                  icon: markIcon(SyncMark.waiting),
                  label: '$uncounted perubahan belum dihitung',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Hides every amount in ARTA, or shows them again.
class _Eye extends ConsumerWidget {
  const _Eye();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(hiddenAmountsProvider) ?? false;
    return IconButton(
      tooltip: hidden ? 'Tampilkan nominal' : 'Sembunyikan nominal',
      color: artaColors.onSurfaceVariant,
      iconSize: 20,
      onPressed: ref.read(hiddenAmountsProvider.notifier).toggle,
      icon: Icon(
        hidden ? Icons.visibility_off_rounded : Icons.visibility_rounded,
      ),
    );
  }
}

/// One of two equal halves below the total.
class _Half extends StatelessWidget {
  const _Half(this.label, this.amount);

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) => Expanded(
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: artaColors.onSurfaceVariant),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AmountText(
              formatRupiah(amount),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
    ),
  );
}

class _MoneySkeleton extends StatelessWidget {
  const _MoneySkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat total uang',
    excludeSemantics: true,
    child: Skeletonizer(
      effect: skeletonEffect(context),
      child: Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            const Text('Total uang'),
            Text(
              'Rp1.000.000',
              maxLines: 1,
              style: Theme.of(context).textTheme.displaySmall
                  ?.copyWith(fontSize: 31),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A thick card of dark glass, pressed with the mountain of the mark. It lies
/// still.
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  static const thickness = 8.0;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _CardPainter(),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22 + thickness),
      child: Material(type: MaterialType.transparency, child: child),
    ),
  );
}

class _CardPainter extends CustomPainter {
  const _CardPainter();

  static const _corner = BorderRadius.all(Radius.circular(30));

  @override
  void paint(Canvas canvas, Size size) {
    const thickness = _Card.thickness;
    final face = Offset.zero & Size(size.width, size.height - thickness);
    final shape = _corner.toRSuperellipse(face);

    // The side of the card.
    for (var step = 4; step >= 1; step--) {
      canvas.drawRSuperellipse(
        shape.shift(Offset(0, thickness * step / 4)),
        Paint()
          ..color = Color.lerp(
            const Color(0xFF4A4A4F),
            const Color(0xFF111113),
            step / 4,
          )!,
      );
    }

    canvas.drawRSuperellipse(
      shape,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF323236), Color(0xFF1A1A1C), Color(0xFF232326)],
          stops: [0, 0.6, 1],
        ).createShader(face),
    );

    canvas.save();
    canvas.clipRSuperellipse(shape);
    // Pressed into the card: a dark edge above, a bright one below.
    final width = min(face.width * 0.62, 260.0);
    canvas.save();
    canvas.translate(face.right - width * 0.82, face.center.dy - width * 0.52);
    canvas.scale(width / 100);
    for (final (part, light) in [(markLeft, 0.050), (markRight, 0.026)]) {
      canvas.drawPath(
        part.shift(const Offset(0, 0.7)),
        Paint()..color = Colors.white.withValues(alpha: 0.05),
      );
      canvas.drawPath(part, Paint()..color = const Color(0xFF1D1D20));
      canvas.drawPath(
        part,
        Paint()..color = Colors.white.withValues(alpha: light),
      );
    }
    canvas.restore();
    // The light that falls across it.
    canvas.drawRect(
      face,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            for (final light in const [0.0, 0.0, 0.075, 0.0, 0.0])
              Colors.white.withValues(alpha: light),
          ],
          stops: const [0, 0.28, 0.42, 0.58, 1],
        ).createShader(face),
    );
    canvas.restore();

    canvas.drawRSuperellipse(
      shape.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            for (final light in const [0.55, 0.16, 0.08, 0.26])
              Colors.white.withValues(alpha: light),
          ],
          stops: const [0, 0.35, 0.7, 1],
        ).createShader(face),
    );
  }

  @override
  bool shouldRepaint(_CardPainter oldDelegate) => false;
}
