import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'theme.dart';

/// The ARTA mark: a gunungan, the mountain that opens a wayang play, drawn as
/// an "A". Two sides meet in one peak: what you have in solid white, what you
/// are heading for in glass (docs/03-design-guidelines.md).
///
/// The same drawing and timing as web/index.html and tool/make_icons.py.
class ArtaMark extends StatelessWidget {
  const ArtaMark({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'ARTA',
    image: true,
    child: CustomPaint(
      size: Size.square(size),
      painter: MarkPainter(const AlwaysStoppedAnimation(1)),
    ),
  );
}

/// Draws the mark while it forms: both sides rise from the ground, close into
/// one mountain, and the light settles on the left.
class MarkPainter extends CustomPainter {
  MarkPainter(this.formed) : super(repaint: formed);

  /// 0 is nothing yet, 1 the finished mark.
  final Animation<double> formed;

  static const duration = Duration(milliseconds: 1000);

  // On a canvas of 100 by 100.
  static final left = Path()
    ..moveTo(50, 9)
    ..cubicTo(40, 34, 20, 58, 12, 90)
    ..lineTo(33, 90)
    ..cubicTo(37, 76, 43, 66, 50, 57)
    // Reaches just over the fold, or a hairline shows between the sides.
    ..lineTo(50.3, 57)
    ..lineTo(50.3, 9)
    ..close();
  static final right = Path()
    ..moveTo(50, 9)
    ..cubicTo(60, 34, 80, 58, 88, 90)
    ..lineTo(67, 90)
    ..cubicTo(63, 76, 57, 66, 50, 57)
    ..close();

  static const _riseLeft = Interval(0, 0.56, curve: Curves.easeInOutCubic);
  static const _riseRight = Interval(0.1, 0.66, curve: Curves.easeInOutCubic);
  static const _close = Interval(0.38, 0.88, curve: Curves.easeInOutCubic);
  static const _settle = Interval(0.62, 1, curve: Curves.easeOutCubic);

  @override
  void paint(Canvas canvas, Size size) {
    final t = formed.value;
    canvas.scale(size.width / 100);
    final apart = 9 * (1 - _close.transform(t));
    final settled = _settle.transform(t);
    _side(canvas, right, apart, _riseRight.transform(t), [
      1 - 0.20 * settled,
      1 - 0.64 * settled,
    ]);
    _side(canvas, left, -apart, _riseLeft.transform(t), const [1, 1]);
  }

  void _side(
    Canvas canvas,
    Path path,
    double dx,
    double risen,
    List<double> light,
  ) {
    if (risen == 0) return;
    const box = Rect.fromLTRB(-20, 0, 120, 100);
    Shader vertical(double from, double to, List<double> alphas) =>
        ui.Gradient.linear(Offset(0, from), Offset(0, to), [
          for (final alpha in alphas)
            artaColors.onSurface.withValues(alpha: alpha),
        ]);
    canvas.save();
    canvas.translate(dx, 0);
    if (risen < 1) canvas.saveLayer(box, Paint());
    canvas.drawPath(path, Paint()..shader = vertical(9, 90, light));
    if (risen < 1) {
      // A soft edge that travels from the ground to the peak.
      final edge = 100 * (1 - 1.5 * risen);
      canvas.drawRect(
        box,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = vertical(edge, edge + 50, const [0, 1]),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(MarkPainter oldDelegate) => oldDelegate.formed != formed;
}
