import '../../categories/data/category.dart';

/// Where the money of one period went, as the server worked it out.
class Spending {
  Spending.fromJson(Map<String, dynamic> json)
    : start = DateTime.parse(json['period']['start'] as String),
      end = DateTime.parse(json['period']['end'] as String),
      total = json['total'] as int,
      previous = json['previous'] as int?,
      pieces = [
        for (final piece in json['pieces'] as List)
          (
            kind: PieceKind.values.byName(piece['kind'] as String),
            categoryId: piece['category_id'] as String?,
            bucket: Bucket.values.byName(piece['bucket'] as String),
            amount: piece['amount'] as int,
            percent: piece['percent'] as int?,
            count: piece['count'] as int,
            previous: piece['previous'] as int?,
          ),
      ],
      smallLimit = json['small']['limit'] as int,
      smallTotal = json['small']['total'] as int,
      smallCount = json['small']['count'] as int,
      often = [
        for (final habit in json['small']['often'] as List)
          (
            merchant: habit['merchant'] as String,
            categoryId: habit['category_id'] as String,
            amount: habit['amount'] as int,
            count: habit['count'] as int,
          ),
      ],
      unrecordedOut = json['unrecorded']['out'] as int;

  final DateTime start;
  final DateTime end;
  final int total;

  /// Null when nothing was recorded in the period before.
  final int? previous;

  /// The largest first; one that is only in the period before is 0.
  final List<SpendingPiece> pieces;

  /// What counts as small, and all of it together.
  final int smallLimit;
  final int smallTotal;
  final int smallCount;

  /// The small ones that keep coming back.
  final List<Habit> often;

  /// What reconciling found that nobody wrote down.
  final int unrecordedOut;

  bool get isEmpty => total == 0 && unrecordedOut == 0;
}

/// Its percentage is that of all spending.
typedef SpendingPiece = ({
  PieceKind kind,
  String? categoryId,
  Bucket bucket,
  int amount,
  int? percent,
  int count,
  int? previous,
});

/// Without a merchant it is about the whole category.
typedef Habit = ({String merchant, String categoryId, int amount, int count});
