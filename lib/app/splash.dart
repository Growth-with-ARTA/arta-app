import 'package:flutter/material.dart';

import '../shared/motion.dart';
import '../shared/theme.dart';
import 'opening.dart';
import 'page_clock.dart' if (dart.library.js_interop) 'page_clock_web.dart';

/// Plays the opening once when ARTA starts, then makes way. A tap skips it. Until then neither Beranda nor the sign-in screen may
/// flash by, so [child] is not built yet.
class Splash extends StatefulWidget {
  const Splash({super.key, required this.ready, required this.child});

  final bool ready;
  final Widget child;

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with TickerProviderStateMixin {
  late final _form = AnimationController(
    vsync: this,
    duration: OpeningPainter.duration,
  );

  late final _leave = AnimationController(vsync: this);
  bool _started = false;
  bool _opened = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _play();
  }

  Future<void> _play() async {
    if (MediaQuery.disableAnimationsOf(context)) {
      _form.value = 1;
    } else {
      await _form.forward(
        from: (pageAge.inMilliseconds / OpeningPainter.duration.inMilliseconds)
            .clamp(0, 1),
      );
      if (!mounted) return;
    }
    _open();
  }

  void _skip() {
    _form.value = 1;
    _open();
  }

  @override
  void didUpdateWidget(Splash oldWidget) {
    super.didUpdateWidget(oldWidget);
    _open();
  }

  void _open() {
    if (!widget.ready || !_form.isCompleted || _opened) return;
    _opened = true;
    _leave.duration = motion(context, 560);
    _leave.forward().whenComplete(() {
      if (mounted) setState(() {});
    });
    setState(() {});
  }

  @override
  void dispose() {
    _form.dispose();
    _leave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (_opened) KeyedSubtree(key: const Key('app'), child: widget.child),
      if (!_leave.isCompleted)
        IgnorePointer(
          ignoring: _opened,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _skip,
            child: AnimatedBuilder(
              animation: _leave,
              builder: (context, mark) {
                final leaving = Curves.easeInOutCubic.transform(_leave.value);
                return ColoredBox(
                  color: artaColors.surface.withValues(alpha: 1 - leaving),
                  child: Opacity(
                    opacity: 1 - leaving,
                    child: Transform.scale(
                      scale: 1 + 0.10 * leaving,
                      child: mark,
                    ),
                  ),
                );
              },
              child: Center(
                child: Semantics(
                  label: 'Memuat ARTA',
                  child: CustomPaint(
                    size: const Size.square(OpeningPainter.size),
                    painter: OpeningPainter(_form),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
