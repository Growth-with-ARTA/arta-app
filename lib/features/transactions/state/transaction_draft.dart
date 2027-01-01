import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../accounts/data/account.dart';
import '../../categories/data/category.dart';
import '../data/prepared_transaction.dart';
import '../data/transaction.dart';

/// What is filled in on the form so far: what is still missing, what it comes
/// down to, and how it goes to the server.
class TransactionDraft {
  const TransactionDraft({
    required this.type,
    required this.amount,
    this.fee = 0,
    this.feeInside = false,
    this.accountId,
    this.toAccountId,
    this.categoryId,
    required this.at,
    this.countsOn,
    this.rhythm,
    this.merchant = '',
    this.note = '',
    this.skipBalance = false,
  });

  TransactionDraft.of(PreparedTransaction prepared, DateTime now)
    : this(
        type: prepared.type,
        amount: prepared.amount ?? 0,
        fee: prepared.fee,
        accountId: prepared.accountId,
        toAccountId: prepared.toAccountId,
        categoryId: prepared.categoryId,
        at: prepared.at(now),
        merchant: prepared.merchant,
        note: prepared.note,
      );

  final TransactionType type;

  /// As typed.
  final int amount;
  final int fee;

  /// Whether the fee is part of the amount that was typed.
  final bool feeInside;
  final String? accountId;
  final String? toAccountId;
  final String? categoryId;
  final DateTime at;

  /// The day from which an income counts, when that is not [at].
  final DateTime? countsOn;

  /// The unit and how many of them, only when it comes back.
  final (String, int)? rhythm;
  final String merchant;
  final String note;

  /// Only counts in its period; the balance already includes it.
  final bool skipBalance;

  bool get isTransfer => type == TransactionType.transfer;
  int get feeAmount => type == TransactionType.income ? 0 : fee;
  bool get isDeducted => isTransfer && feeInside && feeAmount > 0;

  /// What arrives; the fee comes on top of it (docs/02 of the API).
  int get net => isDeducted ? amount - feeAmount : amount;

  String? get amountError => amount == 0 ? 'Isi nominalnya.' : null;

  String? get feeError =>
      isDeducted && net <= 0 ? 'Harus lebih kecil dari nominalnya.' : null;

  String? get categoryError =>
      type.category != null && categoryId == null ? 'Pilih kategorinya.' : null;

  String? get walletError {
    if (accountId == null) return 'Pilih dompetnya.';
    if (!isTransfer) return null;
    if (toAccountId == null) return 'Pilih dompet tujuannya.';
    return toAccountId == accountId ? 'Dompet asal dan tujuannya sama.' : null;
  }

  /// A wallet knows nothing from before its opening balance.
  String? dateError(List<Account> accounts) {
    if (skipBalance) return null;
    for (final id in [accountId, if (isTransfer) toAccountId]) {
      final account = accounts.where((a) => a.id == id).firstOrNull;
      if (account != null &&
          DateUtils.dateOnly(at).isBefore(account.openingDate)) {
        return '${account.name} dicatat mulai '
            '${formatDate(account.openingDate)}. Pilih tanggal itu atau '
            'sesudahnya${rhythm == null ? ', atau nyalakan "Saldo tetap"' : ''}.';
      }
    }
    return null;
  }

  bool isComplete(List<Account> accounts) => [
    amountError,
    feeError,
    categoryError,
    walletError,
    dateError(accounts),
  ].every((error) => error == null);

  /// Whether it can be saved without the form, which offers nothing archived.
  bool isReady(List<Account> accounts, List<Category> categories) =>
      isComplete(accounts) &&
      [
        accountId,
        if (isTransfer) toAccountId,
      ].every((id) => accounts.any((a) => a.id == id && !a.archived)) &&
      (isTransfer ||
          categories.any(
            (c) => c.id == categoryId && !c.archived && c.type == type.category,
          ));

  /// The type cannot change any more once it [isNew] no longer.
  Map<String, Object?> fields({required bool isNew}) => {
    if (isNew) 'type': type.name,
    'account_id': accountId,
    if (isTransfer) 'to_account_id': toAccountId else 'category_id': categoryId,
    'amount': net,
    'fee': feeAmount,
    if (rhythm case (final unit, final every)) ...{
      'unit': unit,
      'every': every,
      'next_due': apiDate(at),
    } else ...{
      'occurred_at': apiMoment(at),
      if (countsOn case final day?) 'counts_on': apiDate(day),
      if (skipBalance || !isNew) 'skip_balance': skipBalance,
    },
    'merchant': isTransfer ? '' : merchant.trim(),
    'note': note.trim(),
  };
}

/// The wallet of the latest transaction, or else the first with money in it.
String? usualAccount(
  List<Account> accounts,
  List<Transaction> transactions, {
  String? except,
}) {
  final active = accounts.where((a) => !a.archived && a.id != except);
  final last = transactions.firstOrNull?.accountId;
  return (active.where((a) => a.id == last).firstOrNull ??
          active.where((a) => !a.isDebt).firstOrNull ??
          active.firstOrNull)
      ?.id;
}

/// Puts the four [categories] that were used most in the last 90 days first.
/// The others keep their places, so they stay where one looks for them.
List<Category> frequentFirst(
  List<Category> categories,
  List<Transaction> transactions,
  DateTime now,
) {
  final since = now.subtract(const Duration(days: 90));
  final used = <String?, int>{};
  for (final t in transactions) {
    if (t.occurredAt.isAfter(since)) {
      used.update(t.categoryId, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final front =
      (categories.indexed.where((c) => used[c.$2.id] != null).toList()
            ..sort((a, b) {
              final byUse = used[b.$2.id]!.compareTo(used[a.$2.id]!);
              return byUse != 0 ? byUse : a.$1.compareTo(b.$1);
            }))
          .take(4)
          .map((c) => c.$2)
          .toList();
  return [...front, ...categories.where((c) => !front.contains(c))];
}
