import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/sync/local_store.dart';
import '../../transactions/data/transaction.dart';

/// How a budget is doing; the names are those of the API.
enum BudgetStatus {
  safe('Aman', Icons.check_circle_rounded),
  near('Hampir habis', Icons.error_outline_rounded),
  over('Melebihi', Icons.error_rounded);

  const BudgetStatus(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// What the server worked out about a budget for the current period.
class BudgetFigures {
  BudgetFigures.fromJson(Map<String, dynamic> json)
    : spent = json['spent'] as int,
      left = json['left'] as int,
      percent = json['percent'] as int,
      status = BudgetStatus.values.byName(json['status'] as String);

  final int spent;

  /// Negative once it is over.
  final int left;
  final int percent;
  final BudgetStatus status;

  /// "Hampir habis, sisa Rp50.000"
  String get about =>
      '${status.label}${left < 0 ? ' ${formatRupiah(-left)}' : ', sisa ${formatRupiah(left)}'}';
}

/// What the user means to spend per period.
class Budget {
  Budget(this.row, this.figures)
    : categoryId = row.data['category_id'] as String?,
      amount = row.data['amount'] as int;

  final LocalRow row;

  /// Null until the server knows the budget as it is here.
  final BudgetFigures? figures;

  /// Null for all spending together.
  final String? categoryId;
  final int amount;

  String get id => row.id;

  String title(Names names) =>
      categoryId == null ? allSpending : names.category(categoryId);

  static const allSpending = 'Semua pengeluaran';

  /// What the user filled in, to compare two versions.
  List<(String label, String value)> get facts => [
    ('Batas per periode', formatRupiah(amount)),
    if (row.data['deleted'] == true) ('Dihapus', 'Ya'),
  ];
}
