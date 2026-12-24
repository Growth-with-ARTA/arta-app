import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/local_row.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/display.dart';
import '../../../shared/mark.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../overview/data/overview.dart';
import '../../overview/state/overview_view_model.dart';

/// Who, when, how much and how current, on one card that can be tilted.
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
    return _TiltingCard(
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const GroupLabel('Total uang'),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: RollingCount(
            overview.totalMoney,
            format: formatRupiah,
            style: Theme.of(context).textTheme.displaySmall
                ?.copyWith(fontSize: 36),
          ),
        ),
        if (overview.totalDebt > 0)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Row(
              spacing: gap,
              children: [
                _Half('Total utang', overview.totalDebt),
                _Half('Posisi bersih', overview.net),
              ],
            ),
          ),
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
            child: Text(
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
                  ?.copyWith(fontSize: 36),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A thick card of dark glass, pressed with the mountain of the mark. It leans
/// towards the pointer or the finger and comes back by itself, and it never
/// takes a tap or a scroll away from what is on it.
class _TiltingCard extends StatefulWidget {
  const _TiltingCard({required this.child});

  final Widget child;

  /// How far it leans at its edges.
  static const _angle = 7 * pi / 180;
  static const thickness = 8.0;

  @override
  State<_TiltingCard> createState() => _TiltingCardState();
}

class _TiltingCardState extends State<_TiltingCard> {
  /// Where it is touched, from -1 to 1 on both axes; null when it is not.
  Offset? _at;
  bool _moved = false;

  void _lean(PointerEvent event) {
    final size = context.size;
    if (size == null || MediaQuery.disableAnimationsOf(context)) return;
    final p = event.localPosition;
    setState(() {
      _moved = true;
      _at = Offset(
        (p.dx / size.width * 2 - 1).clamp(-1, 1),
        (p.dy / size.height * 2 - 1).clamp(-1, 1),
      );
    });
  }

  void _rest(PointerEvent _) {
    if (_at != null) setState(() => _at = null);
  }

  @override
  Widget build(BuildContext context) {
    final face = RepaintBoundary(
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: const EdgeInsets.all(22), child: widget.child),
      ),
    );
    return Listener(
      onPointerDown: _lean,
      onPointerMove: _lean,
      onPointerUp: _rest,
      onPointerCancel: _rest,
      child: MouseRegion(
        opaque: false,
        onHover: _lean,
        onExit: _rest,
        child: TweenAnimationBuilder<Offset>(
          // Lies down from a steep angle when the screen opens.
          tween: Tween(begin: const Offset(-1.6, 2.6), end: _at ?? Offset.zero),
          duration: motion(context, _at != null ? 160 : (_moved ? 620 : 1100)),
          curve: Curves.easeOutCubic,
          builder: (context, lean, face) => Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0011)
              ..rotateX(-lean.dy * _TiltingCard._angle)
              ..rotateY(lean.dx * _TiltingCard._angle),
            child: CustomPaint(painter: _CardPainter(lean), child: face),
          ),
          child: Padding(
            padding: const EdgeInsets.only(bottom: _TiltingCard.thickness),
            child: face,
          ),
        ),
      ),
    );
  }
}

class _CardPainter extends CustomPainter {
  const _CardPainter(this.lean);

  final Offset lean;

  static const _corner = BorderRadius.all(Radius.circular(30));

  @override
  void paint(Canvas canvas, Size size) {
    const thickness = _TiltingCard.thickness;
    final face = Offset.zero & Size(size.width, size.height - thickness);
    final shape = _corner.toRSuperellipse(face);

    // The side of the card, more of it where the card leans away.
    final side = Offset(-lean.dx * 5, thickness - lean.dy * 3);
    for (var step = 4; step >= 1; step--) {
      canvas.drawRSuperellipse(
        shape.shift(side * (step / 4)),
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
    // Pressed into the card: a dark edge above, a bright one below. It lies
    // deeper than the text, so it moves a little less.
    final width = min(face.width * 0.62, 260.0);
    canvas.save();
    canvas.translate(
      face.right - width * 0.82 - lean.dx * 5,
      face.center.dy - width * 0.52 - lean.dy * 5,
    );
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
    // The light glides over it against the lean.
    final glide = -lean.dx * 0.5 - lean.dy * 0.25;
    canvas.drawRect(
      face,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-1 + glide, -1),
          end: Alignment(1 + glide, 1),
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
          begin: Alignment(-1 - lean.dx * 0.4, -1),
          end: Alignment(1 - lean.dx * 0.4, 1),
          colors: [
            for (final light in const [0.55, 0.16, 0.08, 0.26])
              Colors.white.withValues(alpha: light),
          ],
          stops: const [0, 0.35, 0.7, 1],
        ).createShader(face),
    );
  }

  @override
  bool shouldRepaint(_CardPainter oldDelegate) => oldDelegate.lean != lean;
}
