import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/row_actions.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../categories/data/category.dart';
import '../../categories/state/categories_view_model.dart';
import '../../overview/data/overview.dart';
import '../../overview/state/overview_view_model.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../data/budget.dart';
import '../state/budgets_view_model.dart';
import 'saves_rows.dart';

/// What the user means to spend this period, next to what was spent.
class BudgetSection extends ConsumerWidget {
  const BudgetSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgets = ref.watch(budgetsProvider).value ?? const <Budget>[];
    void add() => showArtaSheet<void>(context, (_) => const _BudgetForm(null));
    if (budgets.isEmpty) {
      return EmptyPanel(
        icon: Icons.donut_large_rounded,
        text:
            'Tentukan batas belanja per periode, untuk semua pengeluaran atau '
            'satu kategori. ARTA menunjukkan sisanya.',
        action: Pressable(
          child: FilledButton(
            onPressed: add,
            child: const Text('Tambah anggaran'),
          ),
        ),
      );
    }
    return PanelGroup(
      'Anggaran periode ini',
      children: [
        for (final b in budgets) BudgetRow(b, key: ValueKey(b.id)),
        PanelRow(
          leading: const IconTile(Icons.add_rounded),
          title: 'Tambah anggaran',
          opensPage: false,
          onTap: add,
        ),
      ],
    );
  }
}

class BudgetRow extends ConsumerWidget {
  const BudgetRow(this.budget, {super.key});

  final Budget budget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(namesProvider);
    final figures = budget.figures;
    return MoneyRow(
      row: budget.row,
      icon: names.categoryIcon(budget.categoryId) ?? Icons.donut_large_rounded,
      title: budget.title(names),
      about: figures == null
          ? 'Belum dihitung'
          : '${formatRupiah(figures.spent)} dari '
                '${formatRupiah(budget.amount)}',
      amount: figures == null
          ? formatRupiah(budget.amount)
          : '${figures.percent}%',
      below: figures == null ? null : _Status(figures),
      onTap: () => showArtaSheet<void>(context, (_) => _BudgetSheet(budget.id)),
    );
  }
}

/// The bar, and what it means in words.
class _Status extends StatelessWidget {
  const _Status(this.figures);

  final BudgetFigures figures;

  @override
  Widget build(BuildContext context) {
    final color = switch (figures.status) {
      BudgetStatus.safe => null,
      BudgetStatus.near => artaColors.secondary,
      BudgetStatus.over => artaColors.error,
    };
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          ShareBar(figures.percent, color: color),
          IconLine(figures.status.icon, figures.about, color: color),
        ],
      ),
    );
  }
}

class _BudgetSheet extends ConsumerWidget {
  const _BudgetSheet(this.id);

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budget = ref
        .watch(budgetsProvider)
        .value
        ?.where((b) => b.id == id)
        .firstOrNull;
    if (budget == null) return const Text('Anggaran ini sudah dihapus.');
    final names = ref.watch(namesProvider);
    final overview = ref.watch(overviewProvider);
    final figures = budget.figures;
    void close() => Navigator.of(context).pop();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Semantics(
          header: true,
          child: Text(
            budget.title(names),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        ProblemPanel(
          type: RowType.budget,
          row: budget.row,
          facts: (row) => Budget(row, null).facts,
          onDone: close,
        ),
        if (figures != null) _Status(figures),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (label, value) in budget.facts) FactRow(label, value),
            if (figures != null) ...[
              FactRow('Terpakai', formatRupiah(figures.spent)),
              FactRow(
                figures.left < 0 ? 'Lebih' : 'Sisa',
                formatRupiah(figures.left.abs()),
              ),
              FactRow('Periode', formatRange(overview!.start, overview.end)),
            ],
          ],
        ),
        if (budget.categoryId == null)
          Text(
            'Menghitung semua kebutuhan dan keinginan, termasuk biaya admin.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: artaColors.onSurfaceVariant),
          ),
        Pressable(
          child: FilledButton(
            style: budget.row.hasProblem ? quietButton : null,
            onPressed: () {
              final host = Navigator.of(context, rootNavigator: true).context;
              close();
              showArtaSheet<void>(host, (_) => _BudgetForm(budget));
            },
            child: const Text('Ubah'),
          ),
        ),
        Pressable(
          child: FilledButton(
            style: quietButton,
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final actions = ref.read(rowActionsProvider);
              close();
              await actions.change(RowType.budget, budget.row, {
                'deleted': true,
              });
              showMessage(
                messenger,
                'Anggaran dihapus. Transaksinya tetap ada.',
                onUndo: () => actions.changeLatest(RowType.budget, id, {
                  'deleted': false,
                }),
              );
            },
            child: const Text('Hapus'),
          ),
        ),
      ],
    );
  }
}

class _BudgetForm extends ConsumerStatefulWidget {
  const _BudgetForm(this.budget);

  final Budget? budget;

  @override
  ConsumerState<_BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends ConsumerState<_BudgetForm> with SavesRows {
  final _form = GlobalKey<FormState>();
  late final Budget? _before = widget.budget;
  late final _amount = TextEditingController(
    text: MoneyField.textOf(_before?.amount ?? 0),
  );

  /// The id of a category, or empty for all spending.
  String? _for;
  bool _tried = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _save(String? chosen, String title) {
    setState(() => _tried = true);
    if (!_form.currentState!.validate() || chosen == null) return;
    final amount = MoneyField.amountOf(_amount);
    save(
      (actions) => _before == null
          ? actions.add(RowType.budget, {
              'category_id': chosen.isEmpty ? null : chosen,
              'amount': amount,
            })
          : actions.change(RowType.budget, _before.row, {'amount': amount}),
      'Anggaran tersimpan: $title ${formatRupiah(amount)}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final names = ref.watch(namesProvider);
    final taken = {
      for (final b in ref.watch(budgetsProvider).value ?? const <Budget>[])
        b.categoryId ?? '',
    };
    final options = [
      if (!taken.contains(''))
        ('', Budget.allSpending, Icons.donut_large_rounded),
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        if (c.type == CategoryType.expense &&
            !c.archived &&
            !taken.contains(c.id))
          (c.id, c.name, c.icon),
    ];
    if (_before == null && options.isEmpty) {
      return const Text('Semua kategori pengeluaran sudah punya anggaran.');
    }
    final chosen = _before == null
        ? _for ?? (taken.contains('') ? null : '')
        : _before.categoryId ?? '';
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          Semantics(
            header: true,
            child: Text(
              _before == null
                  ? 'Tambah anggaran'
                  : 'Anggaran ${_before.title(names)}',
              style: text.headlineSmall,
            ),
          ),
          MoneyField(
            controller: _amount,
            label: 'Batas per periode',
            main: true,
            validator: (_) =>
                MoneyField.amountOf(_amount) == 0 ? 'Isi nominalnya.' : null,
          ),
          if (_before == null)
            Choices(
              label: 'Untuk',
              options: options,
              selected: chosen,
              error: _tried && chosen == null ? 'Pilih kategorinya.' : null,
              onSelect: (id) {
                FocusScope.of(context).unfocus();
                setState(() => _for = id);
              },
            ),
          Pressable(
            child: FilledButton(
              onPressed: busy
                  ? null
                  : () => _save(
                      chosen,
                      chosen == null || chosen.isEmpty
                          ? Budget.allSpending.toLowerCase()
                          : names.category(chosen),
                    ),
              child: const Text('Simpan'),
            ),
          ),
        ],
      ),
    );
  }
}
