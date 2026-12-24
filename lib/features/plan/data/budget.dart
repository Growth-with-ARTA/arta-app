import '../../../core/format.dart';
import '../../../core/sync/local_row.dart';
import '../../overview/data/overview.dart';
import '../../transactions/data/transaction.dart';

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
