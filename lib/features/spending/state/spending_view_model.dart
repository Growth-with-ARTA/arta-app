import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../core/sync/local_store.dart';
import '../../../core/sync/row_actions.dart';
import '../../categories/data/category.dart';
import '../../categories/state/categories_view_model.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../data/spending.dart';

/// The running period, and the one before it when that has records. Null until
/// the server has worked it out.
final spendingProvider = Provider<List<Spending>?>((ref) {
  final json = ref.watch(localFactProvider(FactName.spending)).value;
  return json == null
      ? null
      : [
          for (final period in (jsonDecode(json) as Map)['periods'] as List)
            Spending.fromJson(period as Map<String, dynamic>),
        ];
});

/// Which one to begin with: on the first days of a period, the one before it.
int spendingToShow(List<Spending> periods) =>
    periods.first.isEmpty && periods.length > 1 ? 1 : 0;

/// The category to offer to split. Null when there is none, or when the user
/// has decided already.
final splitOfferProvider = Provider<Category?>((ref) {
  final declined = ref.watch(localFactProvider(FactName.splitDeclined));
  if (!declined.hasValue || declined.value != null) return null;
  final all = ref.watch(categoriesProvider).value ?? const <Category>[];
  if (all.any((c) => shoppingParts.contains(currentName(c.name)))) return null;
  return all
      .where(
        (c) =>
            c.name == shopping && c.type == CategoryType.expense && !c.archived,
      )
      .firstOrNull;
});

/// What can move to another category, the newest first. One that the server
/// refused has to be settled in Transaksi before.
final movableProvider = Provider.family<List<Transaction>, String>(
  (ref, categoryId) => [
    for (final t
        in ref.watch(transactionsProvider).value ?? const <Transaction>[])
      if (t.type == TransactionType.expense &&
          t.categoryId == categoryId &&
          !t.row.hasProblem)
        t,
  ],
);

final spendingActionsProvider = Provider<SpendingActions>(SpendingActions.new);

class SpendingActions {
  const SpendingActions(this._ref);

  final Ref _ref;

  /// Adds the parts next to [category], in the same group. What is in it stays.
  Future<void> split(Category category) async {
    final actions = _ref.read(rowActionsProvider);
    for (final name in shoppingParts) {
      await actions.add(RowType.category, {
        'name': name,
        'type': CategoryType.expense.name,
        'bucket': category.bucket!.name,
      });
    }
  }

  Future<void> declineSplit() async {
    final store = await _ref.read(localStoreProvider.future);
    await store?.writeFact(FactName.splitDeclined, 'yes');
  }

  Future<void> move(List<Transaction> transactions, String categoryId) async {
    final actions = _ref.read(rowActionsProvider);
    for (final t in transactions) {
      await actions.change(RowType.transaction, t.row, {
        'category_id': categoryId,
      });
    }
  }

  Future<void> moveBack(Iterable<String> ids, String categoryId) async {
    final actions = _ref.read(rowActionsProvider);
    for (final id in ids) {
      await actions.changeLatest(RowType.transaction, id, {
        'category_id': categoryId,
      });
    }
  }
}
