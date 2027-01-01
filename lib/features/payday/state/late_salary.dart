import '../../categories/data/category.dart';
import '../../profile/data/profile_repository.dart';
import '../../transactions/data/transaction.dart';

/// The period in which an income arrived and the one after it. A salary that
/// comes in the last days of a period is often for the next.
class LateSalary {
  LateSalary._(this.day, int startDay)
    : start = DateTime(
        day.year,
        day.month - (day.day < startDay ? 1 : 0),
        startDay,
      ),
      next = DateTime(
        day.year,
        day.month + (day.day < startDay ? 0 : 1),
        startDay,
      );

  /// For an income that says already that it counts later, whatever it is.
  factory LateSalary.of(Transaction income, Me me) =>
      LateSalary._(_dateOf(income.occurredAt), me.periodStartDay);

  /// Null when there is nothing to ask about an income of [day].
  static LateSalary? find({
    required Me me,
    required DateTime day,
    required String? categoryId,
    required List<Category> categories,
    required List<Transaction> recorded,
    String? except,
  }) {
    final salaries = {
      for (final c in categories)
        if (c.salary) c.id,
    };
    if (!salaries.contains(categoryId)) return null;
    final late = LateSalary._(_dateOf(day), me.periodStartDay);
    if (late.daysLeft > 7) return null;
    return late
      ..isLikelyNext = recorded.any(
        (t) =>
            t.id != except &&
            !t.deleted &&
            t.type == TransactionType.income &&
            salaries.contains(t.categoryId) &&
            late._holds(t.countsOn ?? _dateOf(t.occurredAt)),
      );
  }

  /// The latest salary that came just before the period of [start] and is not
  /// counted in it, which may be why that one still waits for a salary.
  static (Transaction, LateSalary)? before(
    DateTime start, {
    required Me me,
    required List<Category> categories,
    required List<Transaction> recorded,
  }) {
    for (final t in recorded) {
      if (t.deleted || t.type != TransactionType.income || t.countsOn != null) {
        continue;
      }
      final late = find(
        me: me,
        day: t.occurredAt,
        categoryId: t.categoryId,
        categories: categories,
        recorded: const [],
      );
      if (late != null && late.next == start) return (t, late);
    }
    return null;
  }

  final DateTime day;
  final DateTime start;
  final DateTime next;

  /// The period it arrived in has a salary already.
  bool isLikelyNext = false;

  int get daysLeft => DateTime.utc(
    next.year,
    next.month,
    next.day,
  ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;

  bool _holds(DateTime day) => !day.isBefore(start) && day.isBefore(next);

  /// Whether an income that counts from [day] does so in the next period.
  bool isNext(DateTime? day) => day != null && !day.isBefore(next);

  static DateTime _dateOf(DateTime at) => DateTime(at.year, at.month, at.day);
}
