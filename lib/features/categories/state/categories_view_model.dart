import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../core/sync/local_row.dart';
import '../../../core/sync/local_store.dart';
import '../data/category.dart';

/// Every category, archived ones included, in the order of the server.
final categoriesProvider = Provider<AsyncValue<List<Category>>>(
  (ref) => ref
      .watch(localRowsProvider(RowType.category))
      .whenData((rows) => [for (final row in inOrder(rows)) Category(row)]),
);
