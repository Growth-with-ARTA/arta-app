import 'dart:ui';

import 'package:flutter/material.dart';

/// Zero when the system asks for reduced motion.
Duration motion(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

/// Fades and lifts [child] in once, later for a higher [order].
class Entrance extends StatelessWidget {
  const Entrance({super.key, this.order = 0, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final total = 420 + order * 70;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: motion(context, total),
      curve: Interval(order * 70 / total, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Shrinks a little while held and springs back.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child});

  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) => setState(() => _down = down);

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down ? 0.97 : 1,
      duration: motion(context, _down ? 90 : 320),
      curve: _down ? Curves.easeOut : Curves.easeOutBack,
      child: widget.child,
    ),
  );
}

/// Comes into focus: the content of a sheet sharpens while the sheet rises.
class BlurIn extends StatelessWidget {
  const BlurIn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: motion(context, 420),
    curve: const Interval(0.2, 1, curve: Curves.easeOutCubic),
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: ImageFiltered(
        enabled: t < 1,
        imageFilter: ImageFilter.blur(
          sigmaX: 10 * (1 - t),
          sigmaY: 10 * (1 - t),
        ),
        child: child,
      ),
    ),
    child: child,
  );
}

/// Rolls to the next value when a count changes.
class RollingCount extends StatelessWidget {
  const RollingCount(this.value, {super.key, this.style, this.format});

  final int value;
  final String Function(int value)? format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedSwitcher(
      duration: motion(context, 320),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: Offset(0, child.key == ValueKey(value) ? 0.6 : -0.6),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Text(
        format?.call(value) ?? '$value',
        key: ValueKey(value),
        style: style,
      ),
    ),
  );
}
