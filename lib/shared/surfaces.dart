import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/format.dart';
import 'amount_text.dart';
import 'mark.dart';
import 'motion.dart';
import 'theme.dart';

/// The dark room behind every screen: the mountain of the mark, far away and out
/// of focus, under a colourless light. It stays in place while the screen
/// scrolls, so the glass in front of it has something to let through.
class Ambient extends StatelessWidget {
  const Ambient({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _AmbientPainter(),
    isComplex: true,
    child: child,
  );
}

class _AmbientPainter extends CustomPainter {
  const _AmbientPainter();

  /// The room, developed once per size. The web draws every frame anew, and
  /// blurring the mountain each time is most of the work.
  static (Size, ui.Image)? _photo;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    var (taken, photo) = _photo ?? (Size.zero, null);
    if (photo == null || taken != size) {
      photo?.dispose();
      final recorder = ui.PictureRecorder();
      _develop(Canvas(recorder), size);
      final picture = recorder.endRecording();
      photo = picture.toImageSync(size.width.ceil(), size.height.ceil());
      picture.dispose();
      _photo = (size, photo);
    }
    // Out of focus, so one pixel per point is sharp enough on any screen.
    canvas.drawImage(
      photo,
      Offset.zero,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  void _develop(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(all, Paint()..color = artaColors.surface);
    canvas.drawRect(
      all,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(size.width * 0.1, 0),
          max(size.width, size.height) * 0.6,
          [
            for (final share in const [0.35, 0.14, 0.0])
              Colors.white.withValues(alpha: ambientLight * share),
          ],
          const [0, 0.45, 1],
        ),
    );
    // Out of focus already, so no pane has to blur it.
    final width = min(size.width * 1.7, size.height * 1.15);
    canvas.clipRect(all);
    canvas.translate(size.width * 0.66 - width / 2, size.height * 0.02);
    canvas.scale(width / 100);
    for (final (side, light) in [(markRight, 0.24), (markLeft, 0.65)]) {
      canvas.drawPath(
        side,
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.2)
          ..shader = ui.Gradient.linear(
            const Offset(0, 9),
            const Offset(0, 90),
            [
              Colors.white.withValues(alpha: ambientLight * light),
              Colors.white.withValues(alpha: 0),
            ],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_AmbientPainter oldDelegate) => false;
}

/// A pane of glass: a thin film that is brighter where the light falls, and a
/// rim that catches it. A shadow does not show on black, and costs a blur.
///
/// The room behind it has no detail, so it needs no blur. Only a pane over
/// real content sets [blur]: many blurs make Flutter web stutter.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 28,
    this.fill = glassFill,
    this.blur = 0,
    this.tint = Colors.transparent,
    this.onTap,
  });

  final Widget child;
  final double radius;

  /// The film at its brightest and at its faintest corner.
  final (double, double) fill;
  final double blur;

  /// Under the film, to keep text readable over any content.
  final Color tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = smooth(radius);
    Widget pane = DecoratedBox(
      decoration: ShapeDecoration(color: tint, shape: shape),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: fill.$1),
              Colors.white.withValues(alpha: fill.$2),
            ],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: shape,
          // The rim covers the edge. A smooth clip costs the web a mask for every
          // pane.
          clipBehavior: Clip.hardEdge,
          child: InkWell(onTap: onTap, child: child),
        ),
      ),
    );
    if (blur > 0) {
      pane = ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: pane,
        ),
      );
    }
    return CustomPaint(foregroundPainter: _Rim(radius), child: pane);
  }
}

class _Rim extends CustomPainter {
  const _Rim(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final pane = Offset.zero & size;
    canvas.drawRSuperellipse(
      BorderRadius.circular(radius).toRSuperellipse(pane).deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            for (final light in const [0.42, 0.12, 0.05, 0.18])
              Colors.white.withValues(alpha: light),
          ],
          stops: const [0, 0.35, 0.7, 1],
        ).createShader(pane),
    );
  }

  @override
  bool shouldRepaint(_Rim oldDelegate) => oldDelegate.radius != radius;
}

/// The glass card that groups what belongs together. With [onTap] the whole
/// card is the target.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(20),
    this.selected = false,
    this.radius = 28,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final bool selected;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final panel = Glass(
      radius: radius,
      fill: selected ? glassFillSelected : glassFill,
      onTap: onTap,
      child: Padding(padding: padding, child: child),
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
    this.below,
    this.trailing,
    this.onTap,
    this.opensPage = true,
    this.selected = false,
  });

  final Widget leading;
  final String title;
  final String? subtitle;

  /// Under all of it, over the full width.
  final Widget? below;

  /// Shown before the arrow.
  final Widget? trailing;
  final VoidCallback? onTap;

  /// False for a row that acts at once, so it promises no next page.
  final bool opensPage;

  /// Open beside the list.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: 14,
                children: [
                  leading,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        AmountText(title, style: theme.textTheme.titleMedium),
                        if (subtitle case final subtitle?)
                          AmountText(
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
              ?below,
            ],
          ),
        ),
      ),
    );
    if (!selected) return line;
    return Semantics(
      selected: true,
      child: ColoredBox(
        color: Colors.white.withValues(alpha: 0.10),
        child: line,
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
    decoration: ShapeDecoration(color: chipFill, shape: smooth(13)),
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
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.26),
            Colors.white.withValues(alpha: 0.08),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Text(
        name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase(),
        // Fits its circle, whatever the text size of the system.
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w500,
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
/// dims.
Future<T?> showArtaSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: sheetBarrier),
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
        child: Glass(
          radius: 36,
          blur: 36,
          tint: sheetTint,
          fill: sheetFill,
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
    );

/// The button next to the white one, for everything that is not the main
/// action.
ButtonStyle get quietButton => FilledButton.styleFrom(
  backgroundColor: Colors.white.withValues(alpha: 0.12),
  foregroundColor: artaColors.onSurface,
);

/// Only for the confirmation of something that takes access or data away.
ButtonStyle get dangerButton => FilledButton.styleFrom(
  backgroundColor: artaColors.error,
  foregroundColor: artaColors.onError,
);

/// A short confirmation at the bottom, never wider than a card.
void showMessage(
  ScaffoldMessengerState messenger,
  String text, {
  VoidCallback? onUndo,
}) {
  final width = MediaQuery.sizeOf(messenger.context).width;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        // Its amount may be hidden while it shows.
        content: Builder(builder: (_) => AmountText(maskText(text))),
        width: min(width - 2 * pagePadding, 480),
        // Flutter keeps a message with an action until someone closes it.
        persist: false,
        action: onUndo == null
            ? null
            : SnackBarAction(label: 'Urungkan', onPressed: onUndo),
      ),
    );
}

/// The light behind the open tab, which slides to the next one.
class SlidingMarker extends StatelessWidget {
  const SlidingMarker(
    this.selected,
    this.count, {
    super.key,
    this.padding = const EdgeInsets.all(5),
  });

  /// -1 when none is open.
  final int selected;
  final int count;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: selected < 0 ? 0 : 1,
    duration: motion(context, 200),
    child: AnimatedAlign(
      alignment: Alignment(-1 + 2 * max(selected, 0) / (count - 1), 0),
      duration: motion(context, 320),
      curve: Curves.easeOutCubic,
      child: FractionallySizedBox(
        widthFactor: 1 / count,
        heightFactor: 1,
        child: Padding(
          padding: padding,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              shape: const StadiumBorder(),
            ),
          ),
        ),
      ),
    ),
  );
}
