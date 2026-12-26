import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/row_actions.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../transactions/ui/record_form.dart';
import '../data/goal.dart';
import '../data/wish.dart';
import '../state/wishes_view_model.dart';
import 'wish_form.dart';

/// One wish next to what is used now, and what to do about it. ARTA shows the
/// numbers and leaves the decision to the user.
class WishSheet extends ConsumerStatefulWidget {
  const WishSheet(this.id, {super.key});

  final String id;

  @override
  ConsumerState<WishSheet> createState() => _WishSheetState();
}

class _WishSheetState extends ConsumerState<WishSheet> {
  /// The user does not want to wait for the day.
  bool _early = false;

  /// Closes this, then opens another sheet.
  void _next(void Function(BuildContext) open) {
    final host = Navigator.of(context, rootNavigator: true).context;
    Navigator.of(context).pop();
    open(host);
  }

  /// Closes this, changes the wish, and says so.
  Future<void> _change(
    Wish wish,
    Map<String, Object?> fields,
    String done,
    Map<String, Object?> undo,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(rowActionsProvider);
    Navigator.of(context).pop();
    await actions.change(RowType.wish, wish.row, fields);
    showMessage(
      messenger,
      done,
      onUndo: () => actions.changeLatest(RowType.wish, wish.id, undo),
    );
  }

  void _buy(Wish wish) {
    final actions = ref.read(rowActionsProvider);
    _next((host) async {
      final recorded = await showRecordForm(
        host,
        amount: wish.price,
        note: wish.name,
      );
      if (recorded) {
        await actions.changeLatest(RowType.wish, wish.id, {
          'status': WishStatus.bought.name,
        });
      }
    });
  }

  Future<void> _save(Wish wish) async {
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(rowActionsProvider);
    Navigator.of(context).pop();
    // Under the same id, so that one wish never becomes two goals.
    await actions.add(RowType.goal, {
      'name': wish.name,
      'kind': GoalKind.general.name,
      'target_amount': wish.price,
      'priority': GoalPriority.wish.api,
      'status': GoalStatus.active.name,
    }, id: wish.id);
    await actions.change(RowType.wish, wish.row, {
      'status': WishStatus.saved.name,
    });
    showMessage(
      messenger,
      '${wish.name} sekarang ada di Tujuan.',
      onUndo: () async {
        await actions.changeLatest(RowType.goal, wish.id, {
          'status': GoalStatus.archived.name,
        });
        await actions.changeLatest(RowType.wish, wish.id, {
          'status': WishStatus.waiting.name,
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final wish = ref
        .watch(wishesProvider)
        .value
        ?.where((w) => w.id == widget.id)
        .firstOrNull;
    if (wish == null) return const Text('Keinginan ini sudah dihapus.');
    final text = Theme.of(context).textTheme;
    final due = wish.isDue(DateTime.now());
    final deciding = wish.isWaiting && (due || _early);
    // None is white: which one is right is not for ARTA to say.
    Widget button(String label, VoidCallback onPressed) => Pressable(
      child: FilledButton(
        style: quietButton,
        onPressed: onPressed,
        child: Text(label),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Semantics(
          header: true,
          child: Text(
            due ? 'Masih ingin ${wish.name}?' : wish.name,
            style: text.headlineSmall,
          ),
        ),
        ProblemPanel(
          type: RowType.wish,
          row: wish.row,
          facts: (row) => Wish(row, null).facts,
          onDone: () => Navigator.of(context).pop(),
        ),
        _Comparison(wish),
        if (wish.percent case final percent?)
          Text(
            'Harga penuhnya ${formatPercent(percent)} dari rata-rata '
            'pendapatan Anda per periode.',
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wish.reason.isNotEmpty) FactRow('Alasan', wish.reason),
            if (wish.isWaiting)
              FactRow('Menunggu sampai', formatDate(wish.waitUntil))
            else
              FactRow('Status', wish.status.label),
          ],
        ),
        if (deciding) ...[
          button('Beli', () => _buy(wish)),
          button('Tabung dulu', () => _save(wish)),
          button(
            'Tunggu lagi',
            () => _next((host) => showWaitForm(host, wish)),
          ),
          button(
            'Batal beli',
            () => _change(
              wish,
              {'status': WishStatus.cancelled.name},
              '${wish.name} batal dibeli.',
              {'status': WishStatus.waiting.name},
            ),
          ),
          Text(
            'Beli membuka formulir Catat. Tabung dulu menjadikannya tujuan '
            'dengan prioritas Keinginan.',
            style: text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant),
          ),
        ] else if (wish.isWaiting)
          button('Putuskan sekarang', () => setState(() => _early = true))
        // One that was saved for lives on among the goals.
        else if (wish.status != WishStatus.saved)
          button(
            'Pikirkan lagi',
            () => _next((host) => showWaitForm(host, wish)),
          ),
        if (wish.isWaiting)
          button('Ubah', () => _next((host) => showWishForm(host, wish))),
        button(
          'Hapus',
          () => _change(
            wish,
            {'deleted': true},
            '${wish.name} dihapus.',
            {'deleted': false},
          ),
        ),
      ],
    );
  }
}

/// What is used now beside what is wanted, or below each other where there is
/// no room.
class _Comparison extends StatelessWidget {
  const _Comparison(this.wish);

  final Wish wish;

  @override
  Widget build(BuildContext context) {
    final wanted = _Side(
      label: 'Yang diinginkan',
      name: wish.name,
      about: 'Harga penuh',
      amount: wish.price,
    );
    if (wish.current.isEmpty && wish.repairCost == 0) return wanted;
    final now = _Side(
      label: 'Yang sekarang',
      name: wish.current.isEmpty ? 'Yang sudah ada' : wish.current,
      about: 'Biaya memperbaiki',
      amount: wish.repairCost,
    );
    if (MediaQuery.sizeOf(context).width < 340 ||
        MediaQuery.textScalerOf(context).scale(10) > 14) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [now, wanted],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Expanded(child: now),
          Expanded(child: wanted),
        ],
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({
    required this.label,
    required this.name,
    required this.about,
    required this.amount,
  });

  final String label;
  final String name;
  final String about;

  /// 0 when it is not known.
  final int amount;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Panel(
        padding: const EdgeInsets.all(16),
        radius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 14,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                GroupLabel(label),
                Text(name, style: text.bodyLarge),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AmountText(
                  about,
                  style: text.bodySmall?.copyWith(
                    color: artaColors.onSurfaceVariant,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AmountText(
                    amount == 0 ? 'Belum diisi' : formatRupiah(amount),
                    style: text.titleMedium,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
