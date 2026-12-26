import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/hidden_amounts.dart';
import '../core/row_type.dart';
import '../core/sync/local_store.dart';
import '../shared/surfaces.dart';
import '../shared/theme.dart';

/// Hides the amounts, or shows them again, from a tab at the right edge. It can
/// be dragged up and down, and stays there on this device.
class AmountsTab extends ConsumerStatefulWidget {
  const AmountsTab({super.key});

  /// As wide as what is empty beside the text of a panel, so it never covers
  /// an amount.
  static const width = 2 * pagePadding;
  static const _height = 56.0;

  /// Hides the round corners at the right behind the edge of the screen.
  static const _beyond = 18.0;

  /// Above the field to ask something with, which is at the bottom too.
  static const _lowest = 84.0;

  @override
  ConsumerState<AmountsTab> createState() => _AmountsTabState();
}

class _AmountsTabState extends ConsumerState<AmountsTab> {
  /// 0 at the lowest place, 1 at the highest; null until it is dragged.
  double? _dragged;

  Future<void> _keep() async {
    final place = _dragged;
    if (place == null) return;
    final store = await ref.read(localStoreProvider.future);
    await store?.writeFact(FactName.eye, place.toStringAsFixed(3));
  }

  @override
  Widget build(BuildContext context) {
    final hidden = ref.watch(hiddenAmountsProvider) ?? false;
    final kept = ref.watch(localFactProvider(FactName.eye)).value;
    final below = MediaQuery.paddingOf(context).bottom + AmountsTab._lowest;
    final label = hidden ? 'Tampilkan nominal' : 'Sembunyikan nominal';
    final toggle = ref.read(hiddenAmountsProvider.notifier).toggle;
    return LayoutBuilder(
      builder: (context, box) {
        final room = box.maxHeight - below - AmountsTab._height - gap;
        // The keyboard leaves no place for it.
        if (room <= 0) return const SizedBox.shrink();
        final place = (_dragged ?? double.tryParse(kept ?? '') ?? 0).clamp(
          0.0,
          1.0,
        );
        return Stack(
          children: [
            Positioned(
              right: -AmountsTab._beyond,
              bottom: below + place * room,
              width: AmountsTab.width + AmountsTab._beyond,
              height: AmountsTab._height,
              child: Tooltip(
                message: label,
                excludeFromSemantics: true,
                child: Semantics(
                  button: true,
                  label: label,
                  excludeSemantics: true,
                  onTap: toggle,
                  child: GestureDetector(
                    onVerticalDragUpdate: (drag) => setState(
                      () => _dragged =
                          ((_dragged ?? place) - drag.delta.dy / room).clamp(
                            0.0,
                            1.0,
                          ),
                    ),
                    onVerticalDragEnd: (_) => unawaited(_keep()),
                    child: Glass(
                      radius: AmountsTab._beyond,
                      blur: 24,
                      tint: sheetTint,
                      onTap: toggle,
                      child: Padding(
                        padding: const EdgeInsets.only(
                          right: AmountsTab._beyond,
                        ),
                        child: Center(
                          child: Icon(
                            hidden
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            size: 20,
                            color: artaColors.onSurface,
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
