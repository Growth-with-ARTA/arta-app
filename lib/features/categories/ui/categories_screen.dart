import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../core/sync/local_row.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../data/category.dart';
import '../state/categories_view_model.dart';
import 'category_form.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(categoriesProvider).value ?? const <Category>[];
    List<Category> where(bool Function(Category) test) =>
        all.where(test).toList();
    final add = Pressable(
      child: FilledButton(
        onPressed: () => showCategoryForm(context),
        child: const Text('Tambah kategori'),
      ),
    );
    return ArtaPage(
      title: 'Kategori',
      backTo: '/akun',
      onRefresh: ref.read(syncProvider.notifier).sync,
      status: const SyncStatus(),
      children: [
        WhenReady(
          type: RowType.category,
          builder: (context) {
            final groups = [
              for (final (label, items) in [
                for (final bucket in Bucket.values)
                  (
                    bucket.label,
                    where((c) => !c.archived && c.bucket == bucket),
                  ),
                (
                  CategoryType.income.label,
                  where((c) => !c.archived && c.type == CategoryType.income),
                ),
                ('Arsip', where((c) => c.archived)),
              ])
                if (items.isNotEmpty) _Group(label, items),
            ];
            return PanelColumns(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: gap,
                  children: [
                    if (all.isEmpty)
                      const EmptyPanel(
                        icon: Icons.category_rounded,
                        text:
                            'Kategori mengelompokkan pengeluaran dan '
                            'pemasukan.',
                      ),
                    add,
                    ...groups.take(1),
                  ],
                ),
                ...groups.skip(1),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.label, this.items);

  final String label;
  final List<Category> items;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.only(top: 16, bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: GroupLabel(label),
        ),
        for (final item in items)
          PanelRow(
            key: ValueKey(item.id),
            leading: IconTile(
              item.row.mark == SyncMark.synced
                  ? item.icon
                  : markIcon(item.row.mark),
              color: item.row.hasProblem ? artaColors.secondary : null,
            ),
            title: item.name,
            subtitle: markLabel(item.row.mark),
            opensPage: false,
            onTap: () => showCategoryForm(context, item),
          ),
      ],
    ),
  );
}
