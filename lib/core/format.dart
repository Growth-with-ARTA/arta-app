import 'package:intl/intl.dart';

final _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: 0,
);

/// 1250000 becomes "Rp1.250.000", and -5000 "−Rp5.000".
String formatRupiah(int amount) =>
    '${amount < 0 ? '−' : ''}${_rupiah.format(amount.abs())}';

/// 38 becomes "38%", and -5 "−5%".
String formatPercent(int percent) =>
    '${percent < 0 ? '−' : ''}${percent.abs()}%';

/// 5.5 becomes "5,5".
String formatDecimal(num number) =>
    NumberFormat.decimalPattern('id_ID').format(number);

/// 150000000 becomes "150 jt", for an axis.
String formatCompact(num amount) =>
    NumberFormat.compact(locale: 'id_ID').format(amount);

/// "1250000" typed so far becomes "1.250.000".
String formatDigits(int amount) =>
    NumberFormat.decimalPattern('id_ID').format(amount);

/// "14.05"
String formatTime(DateTime time) => DateFormat('HH.mm', 'id_ID').format(time);

/// "25 Des 2026 – 24 Jan 2027"
String formatRange(DateTime start, DateTime end) =>
    '${formatDate(start)} – ${formatDate(end)}';

/// "Hari ini", "Kemarin", "Besok", or "Sabtu, 20 Des"; with the year when it is another.
String formatDay(DateTime day, {required DateTime today}) {
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  return switch (days) {
    0 => 'Hari ini',
    1 => 'Kemarin',
    -1 => 'Besok',
    _ => DateFormat(
      day.year == today.year ? 'EEEE, d MMM' : 'EEEE, d MMM yyyy',
      'id_ID',
    ).format(day),
  };
}

/// A moment exactly as the API writes it, "2026-12-20T02:15:00Z", so that equal
/// moments are equal texts.
String apiMoment(DateTime time) =>
    '${time.toUtc().toIso8601String().split('.').first}Z';

/// A day as the API writes it, "2026-12-20".
String apiDate(DateTime day) => DateFormat('yyyy-MM-dd').format(day);

/// "23 Des 2026". Needs initializeDateFormatting('id_ID'), done in main.
String formatDate(DateTime date) =>
    DateFormat('d MMM yyyy', 'id_ID').format(date);
