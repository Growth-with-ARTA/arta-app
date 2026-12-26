import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../core/sync/local_store.dart';
import '../../overview/state/overview_view_model.dart';
import '../data/wish.dart';

/// The one to decide on first comes first.
final wishesProvider = Provider<AsyncValue<List<Wish>>>((ref) {
  final percents = ref.watch(
    overviewProvider.select((o) => o?.wishes?.percents),
  );
  return ref
      .watch(localRowsProvider(RowType.wish))
      .whenData(
        (rows) => [
          for (final row in rows)
            if (row.data['deleted'] != true || row.hasProblem)
              Wish(row, percents?[row.id]),
        ]..sort((a, b) => a.waitUntil.compareTo(b.waitUntil)),
      );
});
