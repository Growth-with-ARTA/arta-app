import 'package:intl/intl.dart';

final _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: 0,
);

/// 1250000 becomes "Rp1.250.000".
String formatRupiah(int amount) => _rupiah.format(amount);

/// "23 Des 2026". Needs initializeDateFormatting('id_ID'), done in main.
String formatDate(DateTime date) =>
    DateFormat('d MMM yyyy', 'id_ID').format(date);
