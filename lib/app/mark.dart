import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'theme.dart';

/// The ARTA mark: a gunungan, the mountain that opens a wayang play, drawn as
/// an "A". Two sides meet in one peak: what you have in solid white, what you
/// are heading for in glass (docs/03-design-guidelines.md).
///
/// The same drawing as web/index.html and tool/make_icons.py.
class ArtaMark extends StatelessWidget {
  const ArtaMark({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'ARTA',
    image: true,
    child: CustomPaint(size: Size.square(size), painter: const _MarkPainter()),
  );
}

/// The two sides on a canvas of 100 by 100.
final markLeft = Path()
  ..moveTo(50, 9)
  ..cubicTo(40, 34, 20, 58, 12, 90)
  ..lineTo(33, 90)
  ..cubicTo(37, 76, 43, 66, 50, 57)
  // Reaches just over the fold, or a hairline shows between the sides.
  ..lineTo(50.3, 57)
  ..lineTo(50.3, 9)
  ..close();
final markRight = Path()
  ..moveTo(50, 9)
  ..cubicTo(60, 34, 80, 58, 88, 90)
  ..lineTo(67, 90)
  ..cubicTo(63, 76, 57, 66, 50, 57)
  ..close();

/// How solid the glass side is at its peak and at its foot.
const markGlass = (0.80, 0.36);

/// White that changes from [from] to [to] between two heights.
Shader whiteBetween(double top, double bottom, double from, double to) =>
    ui.Gradient.linear(Offset(0, top), Offset(0, bottom), [
      artaColors.onSurface.withValues(alpha: from),
      artaColors.onSurface.withValues(alpha: to),
    ]);

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    canvas.drawPath(
      markRight,
      Paint()..shader = whiteBetween(9, 90, markGlass.$1, markGlass.$2),
    );
    canvas.drawPath(markLeft, Paint()..color = artaColors.onSurface);
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}
