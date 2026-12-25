import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../row_type.dart';
import 'local_row.dart';
import 'local_store.dart';
import 'sync_view_model.dart';

final rowActionsProvider = Provider<RowActions>(RowActions.new);

/// What a user does to their data. It is on the device when the future ends;
/// sending it follows by itself.
class RowActions {
  const RowActions(this._ref);

  final Ref _ref;

  /// Returns the id of the new row, which is [id] when that is given.
  Future<String> add(RowType type, Map<String, Object?> fields, {String? id}) =>
      _do((store) => store.add(type, fields, id: id));

  /// [seen] is the row that the user was looking at.
  Future<void> change(
    RowType type,
    LocalRow seen,
    Map<String, Object?> fields,
  ) => _do((store) => store.change(type, seen, fields));

  /// For undoing: changes the row as it is now.
  Future<void> changeLatest(
    RowType type,
    String id,
    Map<String, Object?> fields,
  ) => _do((store) async {
    final rows = await store.read(type);
    await store.change(type, rows.singleWhere((r) => r.id == id), fields);
  });

  Future<void> discard(RowType type, String id) =>
      _do((store) => store.discard(type, id));

  Future<void> insist(RowType type, LocalRow row) =>
      _do((store) => store.insist(type, row));

  Future<T> _do<T>(Future<T> Function(LocalStore) work) async {
    final store = await _ref.read(localStoreProvider.future);
    final result = await work(store!);
    unawaited(_ref.read(syncProvider.notifier).sync());
    return result;
  }
}
