import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../core/session/session_view_model.dart';
import '../../../core/sync/local_row.dart';
import '../../../core/sync/local_store.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../categories/state/categories_view_model.dart';
import '../../profile/state/me_view_model.dart';
import '../data/transaction.dart';

/// Newest first. A deleted one is left out, unless the user still has to decide
/// about it.
final transactionsProvider = Provider<AsyncValue<List<Transaction>>>(
  (ref) => ref
      .watch(localRowsProvider(RowType.transaction))
      .whenData(
        (rows) =>
            [
              for (final row in rows)
                if (row.data['deleted'] != true || row.hasProblem)
                  Transaction(row),
            ]..sort((a, b) {
              final byTime = b.occurredAt.compareTo(a.occurredAt);
              return byTime != 0 ? byTime : b.id.compareTo(a.id);
            }),
      ),
);

final namesProvider = Provider<Names>(
  (ref) => Names(
    ref.watch(accountsProvider).value ?? const [],
    ref.watch(categoriesProvider).value ?? const [],
  ),
);

/// How many changes the balance of a wallet does not include yet: it comes from
/// the server.
final uncountedProvider = Provider.family<int, String>((ref, accountId) {
  final rows = ref.watch(localRowsProvider(RowType.transaction)).value;
  return {
    for (final row in rows ?? const <LocalRow>[])
      if (row.mark != SyncMark.synced)
        for (final data in [row.data, ?row.server])
          if (data['account_id'] == accountId ||
              data['to_account_id'] == accountId)
            row.id,
  }.length;
});

class TransactionFilter {
  const TransactionFilter({
    this.query = '',
    this.type,
    this.accountId,
    this.categoryId,
    this.thisPeriod = false,
  });

  final String query;
  final TransactionType? type;
  final String? accountId;
  final String? categoryId;
  final bool thisPeriod;

  bool get isEmpty =>
      query.trim().isEmpty &&
      type == null &&
      accountId == null &&
      categoryId == null &&
      !thisPeriod;

  TransactionFilter copyWith({
    String? query,
    TransactionType? Function()? type,
    String? Function()? accountId,
    String? Function()? categoryId,
    bool? thisPeriod,
  }) => TransactionFilter(
    query: query ?? this.query,
    type: type == null ? this.type : type(),
    accountId: accountId == null ? this.accountId : accountId(),
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    thisPeriod: thisPeriod ?? this.thisPeriod,
  );
}

final transactionFilterProvider =
    NotifierProvider<TransactionFilterViewModel, TransactionFilter>(
      TransactionFilterViewModel.new,
    );

class TransactionFilterViewModel extends Notifier<TransactionFilter> {
  @override
  TransactionFilter build() {
    ref.watch(sessionProvider.select((s) => s.userId));
    return const TransactionFilter();
  }

  void set(TransactionFilter filter) => state = filter;
}

final filteredTransactionsProvider = Provider<List<Transaction>>((ref) {
  final all = ref.watch(transactionsProvider).value ?? const <Transaction>[];
  final filter = ref.watch(transactionFilterProvider);
  if (filter.isEmpty) return all;
  final names = ref.watch(namesProvider);
  final me = filter.thisPeriod ? ref.watch(meProvider) : null;
  final query = filter.query.trim().toLowerCase();
  bool matches(Transaction t) {
    final day = DateUtils.dateOnly(t.occurredAt);
    return (filter.type == null || t.type == filter.type) &&
        (filter.accountId == null || t.touches(filter.accountId!)) &&
        (filter.categoryId == null || t.categoryId == filter.categoryId) &&
        (me == null ||
            !day.isBefore(me.periodStart) && !day.isAfter(me.periodEnd)) &&
        '${names.title(t)} ${names.about(t)}'.toLowerCase().contains(query);
  }

  return all.where(matches).toList();
});
