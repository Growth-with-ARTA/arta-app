import 'package:intl/intl.dart';

final _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: 0,
);

/// 1250000 becomes "Rp1.250.000".
String formatRupiah(int amount) => _rupiah.format(amount);

/// "1250000" typed so far becomes "1.250.000".
String formatDigits(int amount) =>
    NumberFormat.decimalPattern('id_ID').format(amount);

/// "14.05"
String formatTime(DateTime time) => DateFormat('HH.mm', 'id_ID').format(time);

/// "25 Des 2026 – 24 Jan 2027"
String formatRange(DateTime start, DateTime end) =>
    '${formatDate(start)} – ${formatDate(end)}';

/// "23 Des 2026". Needs initializeDateFormatting('id_ID'), done in main.
String formatDate(DateTime date) =>
    DateFormat('d MMM yyyy', 'id_ID').format(date);
