import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/sync/local_row.dart';
import '../../accounts/data/account.dart';
import '../../categories/data/category.dart';

/// The names are those of the API.
enum TransactionType {
  expense('Pengeluaran', Icons.north_east_rounded),
  income('Pemasukan', Icons.south_west_rounded),
  transfer('Transfer', Icons.swap_horiz_rounded),

  /// Only made by comparing a balance.
  adjustment('Penyesuaian saldo', Icons.balance_rounded);

  const TransactionType(this.label, this.icon);

  final String label;
  final IconData icon;

  /// What a user can record.
  static const recordable = [expense, income, transfer];

  CategoryType? get category => switch (this) {
    expense => CategoryType.expense,
    income => CategoryType.income,
    transfer || adjustment => null,
  };
}

class Transaction {
  Transaction(this.row)
    : type = TransactionType.values.byName(row.data['type'] as String),
      accountId = row.data['account_id'] as String,
      toAccountId = row.data['to_account_id'] as String?,
      amount = row.data['amount'] as int,
      fee = row.data['fee'] as int? ?? 0,
      categoryId = row.data['category_id'] as String?,
      // Something that comes back has a day instead.
      occurredAt = DateTime.parse(
        (row.data['occurred_at'] ?? row.data['next_due']) as String,
      ).toLocal(),
      countsOn = switch (row.data['counts_on']) {
        final String day when day.isNotEmpty => DateTime.parse(day),
        _ => null,
      },
      merchant = row.data['merchant'] as String? ?? '',
      note = row.data['note'] as String? ?? '',
      skipBalance = row.data['skip_balance'] as bool? ?? false,
      deleted = row.data['deleted'] as bool? ?? false;

  final LocalRow row;
  final TransactionType type;

  /// The wallet it comes from, or the only one.
  final String accountId;
  final String? toAccountId;

  /// Positive, except for an adjustment.
  final int amount;
  final int fee;
  final String? categoryId;
  final DateTime occurredAt;

  /// The day from which an income counts in its period, when that is not the
  /// day it arrived.
  final DateTime? countsOn;
  final String merchant;
  final String note;

  /// The balance already includes it, so it only counts in its period.
  final bool skipBalance;
  final bool deleted;

  String get id => row.id;

  bool touches(String account) =>
      accountId == account || toAccountId == account;

  /// With the sign it has for the user's money; a transfer has none.
  String get signedAmount => switch (type) {
    TransactionType.expense => '−${formatRupiah(amount)}',
    TransactionType.income => '+${formatRupiah(amount)}',
    TransactionType.transfer => formatRupiah(amount),
    TransactionType.adjustment =>
      '${amount < 0 ? '−' : '+'}${formatRupiah(amount.abs())}',
  };
}

/// What transactions refer to by id. On a first sync a wallet can arrive after
/// its transactions, so every name has a stand-in.
class Names {
  Names(List<Account> accounts, List<Category> categories)
    : _accounts = {for (final a in accounts) a.id: a},
      _categories = {for (final c in categories) c.id: c};

  final Map<String, Account> _accounts;
  final Map<String, Category> _categories;

  String account(String? id) => _accounts[id]?.name ?? 'Dompet';

  String category(String? id) => _categories[id]?.name ?? 'Tanpa kategori';

  String title(Transaction t) => switch (t.type) {
    TransactionType.adjustment => t.type.label,
    TransactionType.transfer =>
      '${account(t.accountId)} → ${account(t.toAccountId)}',
    _ when t.merchant.isNotEmpty => t.merchant,
    _ => category(t.categoryId),
  };

  /// What the title leaves out.
  String about(Transaction t) => [
    if (t.type.category != null) ...[
      if (t.merchant.isNotEmpty) category(t.categoryId),
      account(t.accountId),
    ] else if (t.type == TransactionType.adjustment)
      account(t.accountId)
    else
      t.type.label,
    if (t.skipBalance) 'saldo tetap',
    if (t.note.isNotEmpty) t.note,
  ].join(' · ');

  IconData icon(Transaction t) => categoryIcon(t.categoryId) ?? t.type.icon;

  IconData? categoryIcon(String? id) => _categories[id]?.icon;

  /// Paying a debt costs interest rather than an admin fee (docs/02 of the API).
  String feeLabel(String? toAccountId) =>
      _accounts[toAccountId]?.isDebt ?? false
      ? 'Bunga atau biaya pinjaman'
      : 'Biaya admin';

  static const countsLabel = 'Dihitung mulai';

  /// Everything there is to read, and to compare two versions.
  List<(String label, String value)> facts(Transaction t) => [
    ('Nominal', t.signedAmount),
    if (t.fee > 0) (feeLabel(t.toAccountId), formatRupiah(t.fee)),
    if (t.categoryId != null) ('Kategori', category(t.categoryId)),
    if (t.type == TransactionType.transfer) ...[
      ('Dari', account(t.accountId)),
      ('Ke', account(t.toAccountId)),
    ] else
      ('Dompet', account(t.accountId)),
    ('Waktu', '${formatDate(t.occurredAt)}, ${formatTime(t.occurredAt)}'),
    if (t.countsOn case final day?) (countsLabel, formatDate(day)),
    if (t.skipBalance) ('Saldo dompet', 'Tidak diubah'),
    if (t.merchant.isNotEmpty) ('Tempat', t.merchant),
    if (t.note.isNotEmpty) ('Catatan', t.note),
    if (t.deleted) ('Dihapus', 'Ya'),
  ];
}
