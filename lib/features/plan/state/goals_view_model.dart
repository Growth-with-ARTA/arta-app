import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/row_type.dart';
import '../../../core/session/session_view_model.dart';
import '../../../core/sync/local_row.dart';
import '../../../core/sync/local_store.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../overview/state/overview_view_model.dart';
import '../data/goal.dart';

/// In the order of the server; what it does not list yet comes last.
final goalsProvider = Provider<AsyncValue<List<Goal>>>((ref) {
  final figures = ref.watch(overviewProvider)?.goals ?? const {};
  final order = figures.keys.toList();
  int place(Goal g) => switch (order.indexOf(g.id)) {
    -1 => order.length,
    final i => i,
  };
  final entries = ref.watch(_entriesProvider);
  return ref
      .watch(localRowsProvider(RowType.goal))
      .whenData(
        (rows) => [
          for (final row in rows)
            Goal(row, entries[row.id] ?? const [], figures[row.id]),
        ]..sort((a, b) => place(a).compareTo(place(b))),
      );
});

/// By goal, newest first. Those of a deleted transaction do not count, until it
/// comes back.
final _entriesProvider = Provider<Map<String, List<GoalEntry>>>((ref) {
  final rows = ref.watch(localRowsProvider(RowType.goalEntry)).value;
  if (rows == null || rows.isEmpty) return const {};
  final gone = {
    for (final t
        in ref.watch(localRowsProvider(RowType.transaction)).value ??
            const <LocalRow>[])
      if (t.data['deleted'] == true) t.id,
  };
  final byGoal = <String, List<GoalEntry>>{};
  for (final row in rows) {
    if (!row.hasProblem &&
        (row.data['deleted'] == true ||
            gone.contains(row.data['transaction_id']))) {
      continue;
    }
    final entry = GoalEntry(row);
    (byGoal[entry.goalId] ??= []).add(entry);
  }
  for (final entries in byGoal.values) {
    entries.sort((a, b) => b.day.compareTo(a.day));
  }
  return byGoal;
});

final goalOrderProvider = Provider<GoalOrder>(GoalOrder.new);

/// The order of the goals has no version, so changing it needs a connection.
class GoalOrder {
  const GoalOrder(this._ref);

  final Ref _ref;

  /// Puts a goal before the others of its priority.
  Future<void> putFirst(String id) async {
    final known = _ref.read(overviewProvider)?.goals.keys ?? const <String>[];
    await guarded(
      () => _ref
          .read(authorizedDioProvider)
          .put<void>(
            '/goals/order',
            data: {
              'ids': [id, ...known.where((other) => other != id)],
            },
          ),
    );
    await _ref.read(syncProvider.notifier).sync();
  }
}
