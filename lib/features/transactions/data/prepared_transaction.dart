import 'transaction.dart';

/// What ARTA made of a sentence. Nothing is recorded until the user saves it,
/// and what was not clear is null.
class PreparedTransaction {
  PreparedTransaction.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      type = TransactionType.values.byName(json['type'] as String),
      amount = json['amount'] as int?,
      accountId = json['account_id'] as String?,
      categoryId = json['category_id'] as String?,
      day = DateTime.parse(json['occurred_on'] as String),
      merchant = json['merchant'] as String,
      note = json['note'] as String;

  /// The transaction gets this id, and a correction keeps it, so one draft is
  /// never recorded twice.
  final String id;
  final TransactionType type;
  final int? amount;
  final String? accountId;
  final String? categoryId;
  final DateTime day;
  final String merchant;
  final String note;

  /// On [day], at the time of [now]: that keeps the order of recording.
  DateTime at(DateTime now) {
    final at = DateTime(
      day.year,
      day.month,
      day.day,
      now.hour,
      now.minute,
      now.second,
    );
    return at.isAfter(now) ? now : at;
  }
}
