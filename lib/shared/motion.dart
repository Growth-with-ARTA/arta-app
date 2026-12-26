import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'amount_text.dart';

/// Zero when the system asks for reduced motion.
Duration motion(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

/// Fades and lifts [child] in once, later for a higher [order]. It only paints:
/// building or laying out every panel for each frame costs the web memory.
class Entrance extends StatefulWidget {
  const Entrance({super.key, this.order = 0, required this.child});

  final int order;
  final Widget child;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final int _total = 420 + widget.order * 70;
  late final _controller = AnimationController(vsync: this);
  late final _shown = CurvedAnimation(
    parent: _controller,
    curve: Interval(widget.order * 70 / _total, 1, curve: Curves.easeOutCubic),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.duration != null) return;
    _controller
      ..duration = motion(context, _total)
      ..forward();
  }

  @override
  void dispose() {
    _shown.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _shown,
    child: _Rise(_shown, child: widget.child),
  );
}

class _Rise extends SingleChildRenderObjectWidget {
  const _Rise(this.shown, {required super.child});

  final Animation<double> shown;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRise(shown);
}

/// Paints its child a little lower until it is [shown]. Where it can be tapped
/// is its final place from the start.
class _RenderRise extends RenderProxyBox {
  _RenderRise(this.shown);

  final Animation<double> shown;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    shown.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    shown.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      super.paint(context, offset + Offset(0, 16 * (1 - shown.value)));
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
      child: AmountText(
        format?.call(value) ?? '$value',
        key: ValueKey(value),
        style: style,
      ),
    ),
  );
}
