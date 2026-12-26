import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../categories/data/category.dart';
import '../../categories/state/categories_view_model.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../state/spending_view_model.dart';

/// Every expense in one category, to look at or to move several at once.
class MoveScreen extends ConsumerStatefulWidget {
  const MoveScreen(this.categoryId, {super.key});

  final String categoryId;

  @override
  ConsumerState<MoveScreen> createState() => _MoveScreenState();
}

class _MoveScreenState extends ConsumerState<MoveScreen> {
  final _picked = <String>{};
  bool _busy = false;

  /// It would lie over the button that moves them.
  void _hideMessage() => ScaffoldMessenger.of(context).hideCurrentSnackBar();

  Future<void> _move(List<Transaction> transactions) async {
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(spendingActionsProvider);
    final from = widget.categoryId;
    final to = await showArtaSheet<Category>(context, (_) => _Target(from));
    if (to == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await actions.move(transactions, to.id);
      final ids = [for (final t in transactions) t.id];
      showMessage(
        messenger,
        '${ids.length} transaksi dipindahkan ke ${to.name}.',
        onUndo: () => actions.moveBack(ids, from),
      );
      _picked.clear();
    } catch (_) {
      showMessage(messenger, 'Belum semuanya dipindahkan. Coba lagi.');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final names = ref.watch(namesProvider);
    final all = ref.watch(movableProvider(widget.categoryId));
    final picked = [
      for (final t in all)
        if (_picked.contains(t.id)) t,
    ];
    final months = <DateTime, List<Transaction>>{};
    for (final t in all) {
      final month = DateTime(t.occurredAt.year, t.occurredAt.month);
      (months[month] ??= []).add(t);
    }
    return Stack(
      children: [
        ArtaPage(
          eyebrow: 'Semua periode',
          title: names.category(widget.categoryId),
          amounts: true,
          backTo: '/ke-mana',
          status: const SyncStatus(),
          onRefresh: ref.read(syncProvider.notifier).sync,
          children: [
            if (all.isEmpty)
              WhenReady(
                type: RowType.transaction,
                builder: (_) => const EmptyPanel(
                  icon: Icons.receipt_long_rounded,
                  text: 'Tidak ada pengeluaran di kategori ini.',
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Pilih yang ingin dipindahkan ke kategori lain.',
                      style: TextStyle(color: artaColors.onSurfaceVariant),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        if (picked.length == all.length) {
                          _picked.clear();
                        } else {
                          _hideMessage();
                          _picked.addAll([for (final t in all) t.id]);
                        }
                      }),
                      child: Text(
                        picked.length == all.length
                            ? 'Batal pilih'
                            : 'Pilih semua',
                      ),
                    ),
                  ],
                ),
              ),
            for (final MapEntry(key: month, value: items) in months.entries)
              PanelGroup(
                key: ValueKey(month),
                formatMonthYear(month),
                children: [for (final t in items) _row(names, t)],
              ),
            // Room for the button.
            if (picked.isNotEmpty) const SizedBox(height: 56),
          ],
        ),
        if (picked.isNotEmpty)
          Positioned(
            left: pagePadding,
            right: pagePadding,
            bottom: 12 + MediaQuery.paddingOf(context).bottom,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SizedBox(
                  width: double.infinity,
                  child: Pressable(
                    child: FilledButton(
                      onPressed: _busy ? null : () => _move(picked),
                      child: Text('Pindahkan ${picked.length} transaksi'),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _row(Names names, Transaction t) {
    final checked = _picked.contains(t.id);
    return Semantics(
      key: ValueKey(t.id),
      checked: checked,
      child: AmountRow(
        leading: IconTile(
          checked
              ? Icons.check_box_rounded
              : Icons.check_box_outline_blank_rounded,
        ),
        title: names.title(t),
        about: [
          formatDate(t.occurredAt),
          if (t.note.isNotEmpty) t.note,
        ].join(' · '),
        amount: formatRupiah(t.amount),
        opensPage: false,
        onTap: () => setState(() {
          _hideMessage();
          checked ? _picked.remove(t.id) : _picked.add(t.id);
        }),
      ),
    );
  }
}

class _Target extends ConsumerWidget {
  const _Target(this.from);

  final String from;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Choices<Category>(
    label: 'Pindahkan ke',
    options: [
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        if (c.type == CategoryType.expense && !c.archived && c.id != from)
          (c, c.name, c.icon),
    ],
    selected: null,
    onSelect: (category) => Navigator.of(context).pop(category),
  );
}
