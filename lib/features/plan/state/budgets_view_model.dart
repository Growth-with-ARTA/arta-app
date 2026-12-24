import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../core/sync/local_row.dart';
import '../../../core/sync/local_store.dart';
import '../../categories/state/categories_view_model.dart';
import '../../overview/state/overview_view_model.dart';
import '../data/budget.dart';

/// The one for all spending first, then in the order of the categories. A
/// deleted one is left out, unless the user still has to decide about it.
final budgetsProvider = Provider<AsyncValue<List<Budget>>>((ref) {
  final figures = ref.watch(overviewProvider)?.budgets ?? const {};
  final order = {
    for (final (i, c)
        in (ref.watch(categoriesProvider).value ?? const []).indexed)
      c.id: i,
  };
  int place(Budget b) =>
      b.categoryId == null ? -1 : order[b.categoryId] ?? order.length;
  return ref
      .watch(localRowsProvider(RowType.budget))
      .whenData(
        (rows) => [
          for (final row in rows)
            if (row.data['deleted'] != true || row.hasProblem)
              // What waits here would not match the numbers of the server.
              Budget(row, row.mark == SyncMark.synced ? figures[row.id] : null),
        ]..sort((a, b) => place(a).compareTo(place(b))),
      );
});
