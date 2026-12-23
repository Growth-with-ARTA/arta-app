import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import 'motion.dart';
import 'theme.dart';

/// The flat card that groups what belongs together. With [onTap] the whole
/// card is the target.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.radius = 26,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final panel = Material(
      color: color ?? artaColors.surfaceContainer,
      shape: smooth(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
    return onTap == null ? panel : Pressable(child: panel);
  }
}

/// One line of a list inside a [Panel] without padding.
class PanelRow extends StatelessWidget {
  const PanelRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.opensPage = true,
  });

  final Widget leading;
  final String title;
  final String? subtitle;

  /// Shown before the arrow.
  final Widget? trailing;
  final VoidCallback? onTap;

  /// False for a row that acts at once, so it promises no next page.
  final bool opensPage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            spacing: 14,
            children: [
              leading,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    if (subtitle case final subtitle?)
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: artaColors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              ?trailing,
              if (onTap != null && opensPage)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: artaColors.outline,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The quiet square behind the icon of a row.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.color});

  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: ShapeDecoration(
      color: artaColors.surfaceContainerHigh,
      shape: smooth(13),
    ),
    child: Icon(icon, size: 20, color: color ?? artaColors.onSurface),
  );
}

/// The first letter of a name in a circle.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 40});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: artaColors.surfaceContainerHighest,
      ),
      child: Text(
        name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase(),
        // Fits its circle, whatever the text size of the system.
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w600,
          color: artaColors.onSurface,
        ),
      ),
    ),
  );
}

/// A small fact with an icon, so its meaning never hangs on colour alone.
class InfoChip extends StatelessWidget {
  const InfoChip({
    super.key,
    required this.icon,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: ShapeDecoration(color: chipFill, shape: const StadiumBorder()),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(icon, size: 16, color: color ?? artaColors.onSurfaceVariant),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: artaColors.onSurfaceVariant),
          ),
        ),
      ],
    ),
  );
}

/// A failed load with a way to try again.
class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Semantics(
          liveRegion: true,
          child: Row(
            spacing: 14,
            children: [
              IconTile(Icons.cloud_off_rounded, color: artaColors.error),
              Expanded(child: Text(message)),
            ],
          ),
        ),
        Pressable(
          child: FilledButton(
            onPressed: onRetry,
            child: const Text('Coba lagi'),
          ),
        ),
      ],
    ),
  );
}

/// A frosted sheet that floats just off the edges while the screen behind it
/// dims. The only blurred surface: many of them make Flutter web stutter.
Future<T?> showArtaSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      constraints: const BoxConstraints(maxWidth: 520),
      sheetAnimationStyle: AnimationStyle(
        duration: motion(context, 380),
        reverseDuration: motion(context, 240),
        curve: Curves.easeOutCubic,
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          8,
          8,
          8,
          8 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: smooth(36)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Material(
              color: artaColors.surfaceContainerHigh.withValues(
                alpha: sheetOpacity,
              ),
              shape: smooth(
                36,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 5,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: ShapeDecoration(
                          color: artaColors.outline,
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                    BlurIn(child: builder(context)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

/// The button next to the white one, for everything that is not the main
/// action.
ButtonStyle get quietButton => FilledButton.styleFrom(
  backgroundColor: artaColors.surfaceContainerHighest,
  foregroundColor: artaColors.onSurface,
);

/// Only for the confirmation of something that takes access or data away.
ButtonStyle get dangerButton => FilledButton.styleFrom(
  backgroundColor: artaColors.error,
  foregroundColor: artaColors.onError,
);

/// The icon mark: an "A" that rises like a chart peak, with a coin. The same
/// drawing as tool/make_icons.py.
class ArtaMark extends StatelessWidget {
  const ArtaMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'ARTA',
    image: true,
    child: CustomPaint(size: Size.square(size), painter: const _MarkPainter()),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // The mark covers 29..79 by 27..79 of the 108 unit icon canvas.
    canvas.scale(size.width / 52);
    canvas.translate(-28, -27);
    canvas.drawPath(
      Path()
        ..moveTo(34, 74)
        ..lineTo(54, 32)
        ..lineTo(74, 74),
      Paint()
        ..color = artaColors.onSurface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(
      const Offset(54, 64),
      7,
      Paint()..color = artaColors.secondary,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}

/// A short confirmation at the bottom, never wider than a card.
void showMessage(ScaffoldMessengerState messenger, String text) {
  final width = MediaQuery.sizeOf(messenger.context).width;
  messenger.showSnackBar(
    SnackBar(content: Text(text), width: min(width - 2 * pagePadding, 480)),
  );
}
