import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../core/sync/local_row.dart';
import '../../../core/sync/local_store.dart';
import '../data/account.dart';

/// Every wallet and debt, archived ones included, in the order of the server.
/// Those it does not know yet come last.
final accountsProvider = Provider<AsyncValue<List<Account>>>(
  (ref) => ref
      .watch(localRowsProvider(RowType.account))
      .whenData((rows) => [for (final row in inOrder(rows)) Account(row)]),
);
