import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/hidden_amounts.dart';
import '../core/row_type.dart';
import '../core/sync/local_store.dart';
import '../shared/motion.dart';
import '../shared/surfaces.dart';
import '../shared/theme.dart';

/// Where it is, from 0 to 1: [x] from the left, null at the edge, and [y] from
/// the lowest place up.
typedef _Place = ({double? x, double y});

/// The eye that hides the amounts. It rests as a tab at the right edge, where
/// it only slides up and down. A tap or a pull brings it out as a floating
/// button, and only that one hides amounts; thrown at the edge it is a tab
/// again. Its place is kept on this device.
class AmountsTab extends ConsumerStatefulWidget {
  const AmountsTab({super.key});

  /// As wide as what is empty beside the text of a page, so at the edge it
  /// never covers an amount.
  static const width = 2 * pagePadding;
  static const size = 56.0;

  /// Hides the round corners at the right behind the edge of the screen.
  static const _beyond = 18.0;

  /// How far to pull it before it comes off the edge.
  static const _pull = 20.0;

  /// In dp per second, to the right.
  static const _throw = 500.0;

  /// Where it starts: above the field to ask something with.
  static const _above = 72.0;

  @override
  ConsumerState<AmountsTab> createState() => _AmountsTabState();
}

class _AmountsTabState extends ConsumerState<AmountsTab> {
  static const _channel = MethodChannel('app.arta.finance/edge');

  /// Null until it is moved.
  _Place? _moved;

  /// Its top left corner while a finger holds it.
  Offset? _held;
  bool _heldFloats = false;

  /// Whether the finger last moved to the right. The speed at the end is a
  /// guess, which can point the wrong way after few points.
  bool _toEdge = false;
  List<int> _excluded = const [];

  @override
  void dispose() {
    _exclude(const []);
    super.dispose();
  }

  static _Place? _read(String? kept) {
    final parts = [
      for (final part in (kept ?? '').split(',')) double.tryParse(part),
    ];
    return switch (parts) {
      [final y?] => (x: null, y: y.clamp(0, 1)),
      [final x?, final y?] => (x: x.clamp(0, 1), y: y.clamp(0, 1)),
      _ => null,
    };
  }

  void _put(_Place place) {
    setState(() {
      _moved = place;
      _held = null;
    });
    unawaited(_keep(place));
  }

  Future<void> _keep(_Place place) async {
    final store = await ref.read(localStoreProvider.future);
    await store?.writeFact(
      FactName.eye,
      [?place.x, place.y].map((part) => part.toStringAsFixed(3)).join(','),
    );
  }

  /// Android goes back on a pull from the edge, except from this part of it:
  /// left, top, right and bottom in pixels.
  void _exclude(List<int> rect) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (listEquals(rect, _excluded)) return;
    _excluded = rect;
    unawaited(
      _channel
          .invokeMethod<void>('exclude', rect)
          .catchError((_) {}, test: (e) => e is MissingPluginException),
    );
  }

  void _excludeAt(Rect? tab) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (tab == null) return _exclude(const []);
        final box = context.findRenderObject()! as RenderBox;
        final pixels = MediaQuery.devicePixelRatioOf(context);
        final at = tab.shift(box.localToGlobal(Offset.zero));
        _exclude([
          for (final side in [at.left, at.top, at.right, at.bottom])
            (side * pixels).round(),
        ]);
      });

  @override
  Widget build(BuildContext context) {
    final hidden = ref.watch(hiddenAmountsProvider) ?? false;
    final kept = ref.watch(localFactProvider(FactName.eye));
    // It would jump from where it starts to where it was left.
    if (kept.isLoading && !kept.hasValue) return const SizedBox.shrink();
    final toggle = ref.read(hiddenAmountsProvider.notifier).toggle;
    return LayoutBuilder(
      builder: (context, box) {
        const size = AmountsTab.size;
        final bottom =
            box.maxHeight - MediaQuery.paddingOf(context).bottom - gap - size;
        final tall = bottom - gap;
        // The keyboard leaves no place for it.
        if (tall <= 0) {
          _excludeAt(null);
          return const SizedBox.shrink();
        }
        final edge = box.maxWidth - AmountsTab.width;
        final right = box.maxWidth - gap - size;
        final wide = right - gap;
        final place =
            _moved ??
            _read(kept.value) ??
            (x: null, y: (AmountsTab._above / tall).clamp(0.0, 1.0));

        double up(double top) => ((bottom - top) / tall).clamp(0, 1);
        final floats = _held == null ? place.x != null : _heldFloats;
        final rest = Offset(
          place.x == null ? edge : gap + place.x! * wide,
          bottom - place.y * tall,
        );
        final at = switch (_held) {
          null => rest,
          final held => Offset(
            floats ? held.dx.clamp(gap, edge) : edge,
            held.dy.clamp(gap, bottom),
          ),
        };
        if (_held == null) {
          _excludeAt(floats ? null : at & const Size(AmountsTab.width, size));
        }

        void comeOut() => _put((x: 1, y: place.y));
        void goBack() => _put((x: null, y: place.y));
        final label = switch ((floats, hidden)) {
          (false, _) => 'Keluarkan tombol mata',
          (true, false) => 'Sembunyikan nominal',
          (true, true) => 'Tampilkan nominal',
        };
        final onTap = floats ? toggle : comeOut;
        return Stack(
          children: [
            AnimatedPositioned(
              duration: _held == null ? motion(context, 240) : Duration.zero,
              curve: Curves.easeOutCubic,
              left: at.dx,
              top: at.dy,
              width: floats ? size : AmountsTab.width + AmountsTab._beyond,
              height: size,
              child: Tooltip(
                message: label,
                excludeFromSemantics: true,
                child: Semantics(
                  button: true,
                  label: label,
                  excludeSemantics: true,
                  onTap: onTap,
                  customSemanticsActions: {
                    if (floats)
                      const CustomSemanticsAction(label: 'Tempelkan ke tepi'):
                          goBack,
                  },
                  child: GestureDetector(
                    // Else it lags behind the finger, and cannot reach the edge.
                    dragStartBehavior: DragStartBehavior.down,
                    onPanStart: (_) => setState(() {
                      _held = rest;
                      _heldFloats = place.x != null;
                    }),
                    onPanUpdate: (drag) => setState(() {
                      final held = _held = (_held ?? rest) + drag.delta;
                      if (drag.delta.dx != 0) _toEdge = drag.delta.dx > 0;
                      _heldFloats |= held.dx < edge - AmountsTab._pull;
                    }),
                    onPanCancel: () => setState(() => _held = null),
                    onPanEnd: (drag) {
                      final held = _held ?? rest;
                      final speed = drag.velocity.pixelsPerSecond;
                      final thrown =
                          _toEdge &&
                          speed.dx > AmountsTab._throw &&
                          speed.dx > speed.dy.abs();
                      final docks =
                          !_heldFloats ||
                          thrown ||
                          held.dx > (right + edge) / 2;
                      _put((
                        x: docks ? null : ((held.dx - gap) / wide).clamp(0, 1),
                        y: up(held.dy),
                      ));
                    },
                    child: Glass(
                      radius: floats ? size / 2 : AmountsTab._beyond,
                      blur: 24,
                      tint: sheetTint,
                      onTap: onTap,
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: floats ? 0 : AmountsTab._beyond,
                        ),
                        child: Center(
                          child: Icon(
                            hidden
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            size: floats ? 24 : 20,
                            color: floats
                                ? artaColors.onSurface
                                : artaColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
