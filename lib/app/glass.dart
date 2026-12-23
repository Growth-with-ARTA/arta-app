import 'dart:ui';

import 'package:flutter/material.dart';

import 'motion.dart';
import 'theme.dart';

/// Soft colour light behind the app, which the glass surfaces pick up.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  static Widget _glow(Alignment at, Color color) => Positioned.fill(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: at,
          radius: 0.9,
          colors: [color.withValues(alpha: 0.16), color.withValues(alpha: 0)],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      _glow(const Alignment(-1, -1), artaColors.primary),
      _glow(const Alignment(1.1, -0.4), artaColors.tertiary),
      _glow(const Alignment(-0.2, 1.2), accentSky),
      Positioned.fill(child: child),
    ],
  );
}

/// A translucent card. No blur: many blurred cards make Flutter web stutter,
/// so only sheets and floating bars blur.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: glassFill),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
      side: BorderSide(color: Colors.white.withValues(alpha: glassBorder)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(20), child: child),
    ),
  );
}

/// A frosted sheet that rises from the bottom while the screen behind dims.
Future<void> showGlassSheet(BuildContext context, WidgetBuilder builder) {
  const radius = BorderRadius.vertical(top: Radius.circular(32));
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    sheetAnimationStyle: AnimationStyle(
      duration: motion(context, 380),
      reverseDuration: motion(context, 260),
    ),
    builder: (context) => ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Material(
          color: artaColors.surfaceContainer.withValues(alpha: 0.72),
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: Colors.white.withValues(alpha: glassBorder),
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: artaColors.outline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                builder(context),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
