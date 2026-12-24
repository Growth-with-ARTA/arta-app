import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../shared/mark.dart';
import '../shared/theme.dart';

/// The scene in which the mark comes to be. A line of light opens on the
/// horizon, two threads climb from it to the peak, light fills the two sides,
/// and they close like a gate with the glow of what lies behind.
///
/// web/index.html plays the same scene in CSS, with the same times.
class OpeningPainter extends CustomPainter {
  OpeningPainter(this.scene) : super(repaint: scene);

  /// 0 is darkness, 1 the finished mark.
  final Animation<double> scene;

  static const duration = Duration(milliseconds: 2600);

  /// The size of the mark; the light around it reaches further.
  static const size = 128.0;

  /// How far each side stands from the middle before the gate closes.
  static const _apart = 12.0;

  static final _threads = [
    // Along the outside, and along the inside and up the fold. Both end in
    // the peak at the same moment.
    Path()
      ..moveTo(12, 90)
      ..cubicTo(20, 58, 40, 34, 50, 9),
    Path()
      ..moveTo(33, 90)
      ..cubicTo(37, 76, 43, 66, 50, 57)
      ..lineTo(50, 9),
  ];

  /// Progress of a movement between two moments, in milliseconds.
  double _at(double from, double to, [Curve curve = Curves.easeInOutCubic]) =>
      curve.transform(
        ((scene.value * duration.inMilliseconds - from) / (to - from)).clamp(
          0,
          1,
        ),
      );

  /// Swells until [peak] and dies away.
  double _swell(double from, double peak, double to) =>
      _at(from, peak) - _at(peak, to);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    final white = artaColors.onSurface;

    _glow(
      canvas,
      const Offset(50, 58),
      95,
      95,
      0.26 * _swell(1610, 2180, 2600),
    );

    // The horizon.
    final width = 95 * _at(0, 840, Curves.easeOutCubic);
    final horizon = 1 - _at(1680, 2220);
    if (width > 0 && horizon > 0) {
      canvas.drawRect(
        Rect.fromLTRB(50 - width, 89.6, 50 + width, 90.4),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(50 - width, 0),
            Offset(50 + width, 0),
            [
              white.withValues(alpha: 0),
              white.withValues(alpha: horizon),
              white.withValues(alpha: 0),
            ],
            const [0, 0.5, 1],
          ),
      );
    }

    final apart = _apart * (1 - _at(1570, 2180));
    final settled = _at(2100, 2600, Curves.easeOutCubic);
    // Right first: the left side covers the fold.
    canvas.save();
    canvas.translate(apart, 0);
    _fill(
      canvas,
      markRight,
      _at(1240, 1850),
      1 - (1 - markGlass.$1) * settled,
      1 - (1 - markGlass.$2) * settled,
    );
    canvas.translate(100, 0);
    canvas.scale(-1, 1);
    _thread(canvas);
    canvas.restore();

    canvas.save();
    canvas.translate(-apart, 0);
    _fill(canvas, markLeft, _at(1150, 1760), 1, 1);
    _thread(canvas);
    canvas.restore();

    // The light that escapes as the gate closes.
    _glow(canvas, const Offset(50, 33), 2, 62, _swell(1990, 2180, 2520));
  }

  void _glow(Canvas canvas, Offset at, double rx, double ry, double light) {
    if (light <= 0) return;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(rx, ry);
    canvas.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          1,
          [
            for (final share in const [1.0, 0.3, 0.0])
              artaColors.onSurface.withValues(alpha: light * share),
          ],
          const [0, 0.45, 1],
        ),
    );
    canvas.restore();
  }

  void _thread(Canvas canvas) {
    final drawn = _at(380, 1220);
    final light = 1 - _at(1610, 1990);
    if (drawn == 0 || light == 0) return;
    for (final path in _threads) {
      final metric = path.computeMetrics().single;
      final part = metric.extractPath(0, metric.length * drawn);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = artaColors.onSurface.withValues(alpha: light);
      canvas.drawPath(
        part,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = artaColors.onSurface.withValues(alpha: 0.6 * light)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
      canvas.drawPath(part, paint);
    }
  }

  void _fill(Canvas canvas, Path side, double risen, double peak, double foot) {
    if (risen == 0) return;
    const box = Rect.fromLTRB(0, 0, 100, 100);
    if (risen < 1) canvas.saveLayer(box, Paint());
    canvas.drawPath(side, Paint()..shader = whiteBetween(9, 90, peak, foot));
    if (risen < 1) {
      // A soft edge that travels from the ground to the peak.
      final edge = 100 * (1 - 1.5 * risen);
      canvas.drawRect(
        box,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = whiteBetween(edge, edge + 50, 0, 1),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(OpeningPainter oldDelegate) => oldDelegate.scene != scene;
}
