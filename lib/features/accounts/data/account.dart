import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/sync/local_store.dart';

/// Where money can be. The names in [api] are those of the API.
enum AccountKind {
  bank('bank', 'Rekening bank', Icons.account_balance_rounded),
  ewallet('ewallet', 'E-wallet', Icons.smartphone_rounded),
  emoney('emoney', 'Kartu e-money', Icons.contactless_rounded),
  cash('cash', 'Tunai', Icons.payments_rounded),
  investment('investment', 'Investasi', Icons.trending_up_rounded),
  debt('debt', 'Utang', Icons.receipt_long_rounded);

  const AccountKind(this.api, this.label, this.icon);

  final String api;
  final String label;
  final IconData icon;

  static final money = values.where((k) => k != debt).toList();
}

/// What the money is for.
enum AccountRole {
  daily('daily', 'Harian', 'Uang yang dipakai sehari-hari.'),
  buffer('buffer', 'Cadangan', 'Tabungan yang tidak dipakai harian.'),
  emergency(
    'emergency',
    'Dana darurat',
    'Hanya untuk keadaan yang tidak terduga.',
  ),
  goal('goal', 'Tabungan tujuan', 'Untuk satu tujuan, misalnya laptop.'),
  investment('investment', 'Investasi', 'Uang yang sedang diinvestasikan.'),
  debt('debt', 'Utang', '');

  const AccountRole(this.api, this.label, this.explanation);

  final String api;
  final String label;
  final String explanation;

  static final money = values.where((r) => r != debt).toList();
}

enum DebtType {
  creditCard('credit_card', 'Kartu kredit', Icons.credit_card_rounded),
  paylater('paylater', 'Paylater', Icons.shopping_bag_rounded),
  onlineLoan('online_loan', 'Pinjaman online', Icons.smartphone_rounded),
  installment('installment', 'Cicilan', Icons.receipt_long_rounded),
  loan('loan', 'Pinjaman', Icons.handshake_rounded),
  mortgage('mortgage', 'KPR', Icons.house_rounded);

  const DebtType(this.api, this.label, this.icon);

  final String api;
  final String label;
  final IconData icon;

  /// What these paid for was not recorded as spending, so the payments are.
  bool get usuallyCountsAsNeed => this == installment || this == mortgage;

  /// Only these can be paid off with every bill.
  bool get canBePaidInFull => this == creditCard || this == paylater;
}

/// A wallet: one place where money is, or one debt.
class Account {
  Account(this.row)
    : name = row.data['name'] as String,
      kind = AccountKind.values.firstWhere((k) => k.api == row.data['kind']),
      role = AccountRole.values.firstWhere((r) => r.api == row.data['role']),
      debtType = DebtType.values
          .where((t) => t.api == row.data['debt_type'])
          .firstOrNull,
      countsAsNeed = row.data['counts_as_need'] as bool? ?? false,
      paidInFull = row.data['paid_in_full'] as bool? ?? false,
      openingBalance = row.data['opening_balance'] as int,
      openingDate = DateTime.parse(row.data['opening_date'] as String),
      archived = row.data['archived'] as bool? ?? false,
      balance = (row.data['balance'] ?? row.data['opening_balance']) as int,
      reconciledAt = switch (row.data['reconciled_at']) {
        final String at => DateTime.parse(at).toLocal(),
        _ => null,
      };

  final LocalRow row;
  final String name;
  final AccountKind kind;
  final AccountRole role;
  final DebtType? debtType;
  final bool countsAsNeed;
  final bool paidInFull;
  final int openingBalance;
  final DateTime openingDate;
  final bool archived;

  /// From the server; zero or less for a debt. Only a wallet the server does
  /// not know yet shows what was typed in.
  final int balance;

  /// When it was last compared with the real balance.
  final DateTime? reconciledAt;

  String get id => row.id;
  bool get isDebt => kind == AccountKind.debt;
  IconData get icon => debtType?.icon ?? kind.icon;

  /// What to call it next to its name.
  String get about => debtType?.label ?? '${kind.label} · ${role.label}';

  /// What the user filled in, to read and to compare two versions.
  List<(String label, String value)> get facts => [
    ('Nama', name),
    if (isDebt)
      ('Jenis', debtType?.label ?? '')
    else ...[
      ('Jenis', kind.label),
      ('Peran', role.label),
    ],
    (
      isDebt ? 'Utang di awal' : 'Saldo awal',
      formatRupiah(isDebt ? -openingBalance : openingBalance),
    ),
    ('Dicatat mulai', formatDate(openingDate)),
    if (isDebt)
      ('Pembayaran termasuk kebutuhan', countsAsNeed ? 'Ya' : 'Tidak'),
    if (debtType?.canBePaidInFull ?? false)
      ('Selalu lunas tiap tagihan', paidInFull ? 'Ya' : 'Tidak'),
    ('Diarsipkan', archived ? 'Ya' : 'Tidak'),
  ];
}
