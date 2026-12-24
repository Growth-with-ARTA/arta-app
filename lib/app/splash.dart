import 'package:flutter/material.dart';

import 'mark.dart';
import 'motion.dart';
import 'page_clock.dart' if (dart.library.js_interop) 'page_clock_web.dart';
import 'theme.dart';

/// Forms the mark once when ARTA opens and makes way as soon as the stored
/// session is read. Until then neither Beranda nor the sign-in screen may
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
    duration: MarkPainter.duration,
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
        from: (pageAge.inMilliseconds / MarkPainter.duration.inMilliseconds)
            .clamp(0, 1),
      );
      if (!mounted) return;
    }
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
    _leave.duration = motion(context, 380);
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
          child: AnimatedBuilder(
            animation: _leave,
            builder: (context, mark) {
              final leaving = Curves.easeInOutCubic.transform(_leave.value);
              return ColoredBox(
                color: artaColors.surface.withValues(alpha: 1 - leaving),
                child: Opacity(
                  opacity: 1 - leaving,
                  child: Transform.scale(
                    scale: 1 + 0.14 * leaving,
                    child: mark,
                  ),
                ),
              );
            },
            child: Center(
              child: Semantics(
                label: 'Memuat ARTA',
                child: CustomPaint(
                  size: const Size.square(112),
                  painter: MarkPainter(_form),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
