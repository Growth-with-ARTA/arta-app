import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../accounts/data/account.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../categories/data/category.dart';
import '../../categories/state/categories_view_model.dart';
import '../data/transaction.dart';
import '../state/transactions_view_model.dart';

/// Search, the button for the other filters, and those that are on.
class FilterBar extends ConsumerStatefulWidget {
  const FilterBar({super.key});

  @override
  ConsumerState<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends ConsumerState<FilterBar> {
  late final _query = TextEditingController(
    text: ref.read(transactionFilterProvider).query,
  );

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(transactionFilterProvider);
    final names = ref.watch(namesProvider);
    void set(TransactionFilter next) =>
        ref.read(transactionFilterProvider.notifier).set(next);
    ref.listen(transactionFilterProvider.select((f) => f.query), (_, query) {
      if (query != _query.text) _query.text = query;
    });
    final active = [
      if (filter.type case final type?)
        (type.label, filter.copyWith(type: () => null)),
      if (filter.thisPeriod)
        ('Periode ini', filter.copyWith(thisPeriod: false)),
      if (filter.accountId case final id?)
        (names.account(id), filter.copyWith(accountId: () => null)),
      if (filter.categoryId case final id?)
        (names.category(id), filter.copyWith(categoryId: () => null)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: TextField(
                controller: _query,
                onChanged: (query) => set(filter.copyWith(query: query)),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Cari transaksi',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: artaColors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            Pressable(
              child: IconButton.filled(
                tooltip: 'Filter',
                onPressed: () =>
                    showArtaSheet<void>(context, (_) => const _FilterSheet()),
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(56),
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  foregroundColor: artaColors.onSurface,
                  shape: smooth(16),
                ),
                icon: const Icon(Icons.tune_rounded, size: 20),
              ),
            ),
          ],
        ),
        if (active.isNotEmpty)
          Wrap(
            spacing: 8,
            children: [
              for (final (label, without) in active)
                Semantics(
                  button: true,
                  label: 'Hapus filter $label',
                  excludeSemantics: true,
                  onTap: () => set(without),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => set(without),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Align(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: InfoChip(
                          icon: Icons.close_rounded,
                          label: label,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// Works at once, so the list behind it already shows the result.
class _FilterSheet extends ConsumerWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(transactionFilterProvider);
    final set = ref.read(transactionFilterProvider.notifier).set;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final found = ref.watch(filteredTransactionsProvider).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Filter',
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ),
        Choices<TransactionType?>(
          label: 'Jenis',
          options: [
            (null, 'Semua', null),
            for (final type in TransactionType.values)
              (type, type.label, type.icon),
          ],
          selected: filter.type,
          onSelect: (type) => set(
            // A category belongs to one type only.
            filter.copyWith(type: () => type, categoryId: () => null),
          ),
        ),
        Choices(
          label: 'Waktu',
          options: const [
            (false, 'Semua', null),
            (true, 'Periode ini', Icons.event_rounded),
          ],
          selected: filter.thisPeriod,
          onSelect: (on) => set(filter.copyWith(thisPeriod: on)),
        ),
        Choices<String?>(
          label: 'Dompet',
          options: [
            (null, 'Semua', null),
            for (final a in accounts)
              if (!a.archived || a.id == filter.accountId)
                (a.id, a.name, a.icon),
          ],
          selected: filter.accountId,
          onSelect: (id) => set(filter.copyWith(accountId: () => id)),
        ),
        if (filter.type == null || filter.type!.category != null)
          Choices<String?>(
            label: 'Kategori',
            options: [
              (null, 'Semua', null),
              for (final c in categories)
                if ((!c.archived || c.id == filter.categoryId) &&
                    (filter.type == null || c.type == filter.type!.category))
                  (c.id, c.name, c.icon),
            ],
            selected: filter.categoryId,
            onSelect: (id) => set(filter.copyWith(categoryId: () => id)),
          ),
        Pressable(
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              found == 0 ? 'Tidak ada yang cocok' : 'Lihat $found transaksi',
            ),
          ),
        ),
        if (!filter.isEmpty)
          Pressable(
            child: FilledButton(
              style: quietButton,
              onPressed: () => set(const TransactionFilter()),
              child: const Text('Hapus filter'),
            ),
          ),
      ],
    );
  }
}
