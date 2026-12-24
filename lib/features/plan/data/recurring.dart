import '../../../core/format.dart';
import '../../transactions/data/transaction.dart';

/// How often something comes back; the names of the units are those of the API.
enum Rhythm {
  day('day', 1, 'Setiap hari'),
  week('week', 1, 'Setiap minggu'),
  twoWeeks('week', 2, 'Setiap 2 minggu'),
  month('month', 1, 'Setiap bulan'),
  quarter('month', 3, 'Setiap 3 bulan'),
  year('month', 12, 'Setiap tahun');

  const Rhythm(this.unit, this.every, this.label);

  final String unit;
  final int every;
  final String label;
}

/// A transaction that comes back. It is recorded only when the user says so,
/// and [occurredAt] is the day it is due next.
class Recurring extends Transaction {
  Recurring(super.row)
    : unit = row.data['unit'] as String,
      every = row.data['every'] as int;

  final String unit;
  final int every;

  DateTime get nextDue => occurredAt;

  bool isDue(DateTime now) => !deleted && !nextDue.isAfter(now);

  /// Null for a rhythm that this app does not offer.
  Rhythm? get rhythm => Rhythm.values
      .where((r) => r.unit == unit && r.every == every)
      .firstOrNull;

  String get rhythmLabel =>
      rhythm?.label ??
      'Setiap $every ${switch (unit) {
        'day' => 'hari',
        'week' => 'minggu',
        _ => 'bulan',
      }}';

  /// "Jatuh tempo hari ini", "Terlewat, 20 Des 2026" or "Besok".
  String dueLabel(DateTime now) => switch (formatDay(nextDue, today: now)) {
    'Hari ini' => 'Jatuh tempo hari ini',
    _ when isDue(now) => 'Terlewat, ${formatDate(nextDue)}',
    final day => day,
  };

  /// Everything there is to read, and to compare two versions.
  List<(String label, String value)> facts(Names names) => [
    for (final fact in names.facts(this))
      if (fact.$1 != 'Waktu') fact,
    ('Berulang', rhythmLabel),
    ('Berikutnya', formatDate(nextDue)),
  ];
}
