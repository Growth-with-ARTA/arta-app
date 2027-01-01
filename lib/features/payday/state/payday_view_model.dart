import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/sync/local_store.dart';
import '../../../core/sync/row_actions.dart';
import '../../accounts/data/account.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../categories/data/category.dart';
import '../../insights/state/allocation_view_model.dart';
import '../../profile/data/profile_repository.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/state/transaction_draft.dart';
import '../../transactions/state/transactions_view_model.dart';
import 'late_salary.dart';

/// What to put aside first when the salary came in.
class Payday {
  const Payday({
    required this.role,
    required this.to,
    required this.amount,
    required this.line,
    required this.movable,
    required this.soFar,
  });

  /// What the money is for on the current step of the 7 Tangga.
  final AccountRole role;

  /// Null while there is no wallet for that yet.
  final Account? to;

  /// 0 when nothing is known to suggest.
  final int amount;

  /// What the allocation plan puts first, or null when [amount] is as much as
  /// the last time.
  final AllocationLine? line;

  /// Whether [amount] is no more than the daily money allows today. An older
  /// server does not say.
  final bool movable;

  bool get fromPlan => line != null;

  /// A debt that is due in this period.
  bool get isBill => line?.bill ?? false;

  /// What the plan asks for and cannot be moved today.
  int get rest => (line?.left ?? amount) - amount;

  /// What was already saved in this period; the plan is for the whole of it.
  final int soFar;
}

/// The allocation of today; that of a period that is over is not.
final currentAllocationProvider = Provider.autoDispose<Allocation?>((ref) {
  final today = DateUtils.dateOnly(DateTime.now());
  return switch (ref.watch(allocationProvider)) {
    final a? when !today.isBefore(a.start) && !today.isAfter(a.end) => a,
    _ => null,
  };
});

/// The suggestion for a salary that arrived in the wallet with this id, or for
/// what the plan puts first now.
final paydayProvider = Provider.autoDispose.family<Payday, String?>((
  ref,
  from,
) {
  final allocation = ref.watch(currentAllocationProvider);
  final movable = allocation?.plan?.movable;
  final line = allocation?.plan?.fromSavings
      .where((l) => l.reason != AllocationReason.installment)
      .where((l) => l.kind != AllocationKind.goal && l.left > 0)
      .firstOrNull;
  final role = switch (line?.kind) {
    AllocationKind.debt => AccountRole.debt,
    AllocationKind.emergency => AccountRole.emergency,
    AllocationKind.investment => AccountRole.investment,
    _ => AccountRole.buffer,
  };
  final to = (ref.watch(accountsProvider).value ?? const <Account>[])
      .where((a) => !a.archived && a.id != from)
      .where(
        (a) =>
            line?.accountId == null ? a.role == role : a.id == line!.accountId,
      )
      .firstOrNull;
  final int amount = line?.left ?? ref.watch(lastSavedProvider(to?.id));
  return Payday(
    role: role,
    to: to,
    amount: movable == null ? amount : min(amount, movable.suggested),
    line: line,
    movable: movable != null,
    // That is taken off already.
    soFar: movable == null ? allocation?.savingsSoFar ?? 0 : 0,
  );
});

/// The latest transfer into this wallet, or 0.
final lastSavedProvider = Provider.autoDispose.family<int, String?>(
  (ref, to) =>
      (ref.watch(transactionsProvider).value ?? const <Transaction>[])
          .where((t) => t.type == TransactionType.transfer)
          .where((t) => to != null && t.toAccountId == to)
          .firstOrNull
          ?.amount ??
      0,
);

final paydaysProvider = Provider<Paydays>(Paydays.new);

class Paydays {
  const Paydays(this._ref);

  final Ref _ref;

  /// Whether to ask now that income of [day] was recorded: only for a salary,
  /// and once per period on this device. Saying yes counts as having asked.
  Future<bool> claim({
    required String? categoryId,
    required DateTime day,
  }) async {
    try {
      // Read from the device: no screen that is open may hold these.
      final store = await _ref.read(localStoreProvider.future);
      final json = await store?.readFact(FactName.me);
      if (store == null || json == null) return false;
      final isSalary = (await store.read(RowType.category))
          .any((row) => row.id == categoryId && Category(row).salary);
      if (!isSalary) return false;
      final me = Me.fromJson(jsonDecode(json) as Map<String, dynamic>);
      // Without a connection the device may not know the new period yet.
      final end = me.periodEnd;
      final start = DateUtils.dateOnly(DateTime.now()).isAfter(end)
          ? DateTime(end.year, end.month, end.day + 1)
          : me.periodStart;
      if (DateUtils.dateOnly(day).isBefore(start)) return false;
      final last = await store.readFact(FactName.paydayAsked);
      if (last != null && !DateTime.parse(last).isBefore(start)) return false;
      await store.writeFact(FactName.paydayAsked, apiDate(DateTime.now()));
      return true;
    } catch (_) {
      return false; // The salary itself is saved.
    }
  }

  /// What to ask about the income with this [id], which was recorded without
  /// the form. Null when it is no salary, or not late in its period.
  Future<LateSalary?> late({
    required String id,
    required String? categoryId,
    required DateTime day,
  }) async {
    try {
      final store = await _ref.read(localStoreProvider.future);
      final json = await store?.readFact(FactName.me);
      if (store == null || json == null) return null;
      return LateSalary.find(
        me: Me.fromJson(jsonDecode(json) as Map<String, dynamic>),
        day: day,
        categoryId: categoryId,
        categories: [
          for (final row in await store.read(RowType.category)) Category(row),
        ],
        recorded: [
          for (final row in await store.read(RowType.transaction))
            Transaction(row),
        ],
        except: id,
      );
    } catch (_) {
      return null; // The salary itself is saved.
    }
  }

  /// Keeps a new wallet for [role], and returns its id.
  Future<String> open(RowActions actions, AccountRole role) =>
      actions.add(RowType.account, {
        'name': role.label,
        'kind':
            (role == AccountRole.investment
                    ? AccountKind.investment
                    : AccountKind.bank)
                .api,
        'role': role.api,
        'opening_balance': 0,
        'opening_date': apiDate(DateTime.now()),
      });

  /// Records the transfer, and returns its id.
  Future<String> putAside(
    RowActions actions, {
    required String from,
    required String to,
    required int amount,
  }) => actions.add(
    RowType.transaction,
    TransactionDraft(
      type: TransactionType.transfer,
      amount: amount,
      accountId: from,
      toAccountId: to,
      at: DateTime.now(),
    ).fields(isNew: true),
  );
}
