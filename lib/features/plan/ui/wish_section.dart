import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../overview/state/overview_view_model.dart';
import '../data/wish.dart';
import '../state/wishes_view_model.dart';
import 'wish_form.dart';
import 'wish_sheet.dart';

/// What the user waits with before buying it, and what became of the rest.
class WishSection extends ConsumerStatefulWidget {
  const WishSection({super.key});

  @override
  ConsumerState<WishSection> createState() => _WishSectionState();
}

class _WishSectionState extends ConsumerState<WishSection> {
  bool _showDecided = false;

  @override
  Widget build(BuildContext context) {
    final wishes = ref.watch(wishesProvider).value ?? const <Wish>[];
    final cancelled = ref.watch(
      overviewProvider.select((o) => o?.wishes?.cancelledTotal ?? 0),
    );
    // One with a problem has to be found, whatever was decided.
    bool isOpen(Wish w) => w.isWaiting || w.row.hasProblem;
    final open = wishes.where(isOpen).toList();
    final decided = [
      for (final w in wishes.reversed)
        if (!isOpen(w)) w,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        if (open.isEmpty)
          EmptyPanel(
            icon: WishStatus.waiting.icon,
            text:
                'Ingin membeli sesuatu? Tulis dulu dan beri jeda. Setelah '
                'waktunya habis, ARTA bertanya apakah Anda masih ingin.',
            action: Pressable(
              child: FilledButton(
                onPressed: () => showWishForm(context),
                child: const Text('Tunda keinginan'),
              ),
            ),
          )
        else
          PanelGroup(
            'Jeda beli',
            children: [
              for (final w in open) WishRow(w, key: ValueKey(w.id)),
              PanelRow(
                leading: const IconTile(Icons.add_rounded),
                title: 'Tunda keinginan',
                opensPage: false,
                onTap: () => showWishForm(context),
              ),
            ],
          ),
        if (decided.isNotEmpty)
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                PanelRow(
                  leading: const IconTile(Icons.fact_check_rounded),
                  title: 'Sudah diputuskan',
                  subtitle: cancelled > 0
                      ? 'Batal beli: perkiraan ${formatRupiah(cancelled)}'
                      : '${decided.length} keinginan',
                  opensPage: false,
                  onTap: () => setState(() => _showDecided = !_showDecided),
                ),
                if (_showDecided) ...[
                  if (cancelled > 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                      child: Text(
                        'Jumlah harga yang batal dibeli. Angka ini tidak masuk '
                        'total uang atau tabungan Anda.',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: artaColors.onSurfaceVariant),
                      ),
                    ),
                  for (final w in decided) WishRow(w, key: ValueKey(w.id)),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class WishRow extends StatelessWidget {
  const WishRow(this.wish, {super.key});

  final Wish wish;

  @override
  Widget build(BuildContext context) => MoneyRow(
    row: wish.row,
    icon: wish.status.icon,
    title: wish.name,
    about: wish.about(DateTime.now()),
    amount: formatRupiah(wish.price),
    onTap: () => showArtaSheet<void>(context, (_) => WishSheet(wish.id)),
  );
}
