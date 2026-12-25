import 'transaction.dart';

/// One transaction that ARTA made of a message. Nothing is recorded until the user saves it,
/// and what was not clear is null.
class PreparedTransaction {
  PreparedTransaction.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      type = TransactionType.values.byName(json['type'] as String),
      amount = json['amount'] as int?,
      fee = json['fee'] as int? ?? 0,
      accountId = json['account_id'] as String?,
      toAccountId = json['to_account_id'] as String?,
      categoryId = json['category_id'] as String?,
      day = DateTime.parse(json['occurred_on'] as String),
      merchant = json['merchant'] as String,
      note = json['note'] as String,
      suggested = {
        for (final field in json['suggested'] as List? ?? const [])
          field as String,
      };

  /// The transaction gets this id, and a correction keeps it, so one draft is
  /// never recorded twice.
  final String id;
  final TransactionType type;
  final int? amount;
  final int fee;
  final String? accountId;

  /// Only of a transfer.
  final String? toAccountId;
  final String? categoryId;
  final DateTime day;
  final String merchant;
  final String note;

  /// What the user did not say, and ARTA took from what they usually do:
  /// `account`, `category`, or both.
  final Set<String> suggested;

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
