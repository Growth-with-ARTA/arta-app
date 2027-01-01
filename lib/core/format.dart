import 'dart:math';

import 'package:intl/intl.dart';

final _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: 0,
);

/// Whether the user has covered their amounts. Only HiddenAmounts sets it, and
/// everything that is on screen is built anew then.
bool amountsHidden = false;

/// Always as long, so it does not tell how large the amount is.
const _dots = '••••••';
const amountMask = 'Rp$_dots';

/// An amount of the user: 1250000 becomes "Rp1.250.000", -5000 "−Rp5.000", and
/// either of them "Rp••••••" while amounts are hidden.
String formatRupiah(int amount) =>
    amountsHidden ? amountMask : formatPrice(amount);

/// What something costs on the market, which is no secret.
String formatPrice(int amount) =>
    '${amount < 0 ? '−' : ''}${_rupiah.format(amount.abs())}';

const _scale = 'ribu|rb|juta|jt|miliar|milyar|triliun';

const _words =
    'satu|dua|tiga|empat|lima|enam|tujuh|delapan|sembilan|sepuluh|sebelas|'
    'seratus|belas|puluh|ratus|setengah|koma|nol';

final _amounts = RegExp(
  // "Rp25.000", "Rp 1,5 juta"
  r'\brp\.?\s?\d(?:[\d.,]*\d)?(?:\s?(?:'
  '$_scale'
  r'|k|m)\b)?'
  // "25rb", "1,5 jt"
  r'|\b\d(?:[\d.,]*\d)?\s?(?:'
  '$_scale'
  r'|k)\b'
  // "1.500.000"
  r'|\b\d{1,3}(?:\.\d{3})+\b'
  // "25000", but not the year 2026
  r'|\b(?!(?:19\d\d|20(?!00)\d\d)\b)\d{4,}\b'
  // "dua juta lima ratus ribu", "sejuta"
  r'|\b(?:se(?:ribu|juta|miliar|milyar)|(?:(?:'
  '$_words'
  r')\s+)+(?:'
  '$_scale'
  r'))(?:\s+(?:'
  '$_words|$_scale'
  r'))*\b',
  caseSensitive: false,
);
final _unfinished = RegExp(
  r'(?:\d[\d.,]*|\b(?:'
  '$_words'
  r')(?:\s+(?:'
  '$_words'
  r'))*)\s?$',
  caseSensitive: false,
);

/// Hides the amounts in a text that somebody wrote. The last number of one that
/// [isComing] in may turn out to be an amount.
String maskText(String text, {bool isComing = false}) {
  if (!amountsHidden) return text;
  final masked = text.replaceAll(_amounts, amountMask);
  return isComing ? masked.replaceFirst(_unfinished, '') : masked;
}

/// How a screen reader says [text], which would read out the dots.
String spoken(String text) => amountsHidden
    ? text.replaceAll(RegExp('(?:Rp)?$_dots'), 'nominal disembunyikan')
    : text;

/// 38 becomes "38%", and -5 "−5%".
String formatPercent(int percent) =>
    '${percent < 0 ? '−' : ''}${percent.abs()}%';

/// 5.5 becomes "5,5".
String formatDecimal(num number) =>
    NumberFormat.decimalPattern('id_ID').format(number);

/// An amount of the user on an axis: 150000000 becomes "150 jt".
String formatCompact(num amount) => amountsHidden
    ? _dots
    : NumberFormat.compact(locale: 'id_ID').format(amount);

/// A price on an axis whose lines are [step] apart, with as many decimals as
/// it takes to tell them apart: "18,4 rb", "2,14 jt", "880 jt".
String formatAxis(num value, num step) {
  final (unit, word) = switch (value.abs()) {
    >= 1e9 => (1e9, ' M'),
    >= 1e6 => (1e6, ' jt'),
    >= 1e3 => (1e3, ' rb'),
    _ => (1.0, ''),
  };
  var decimals = 0;
  while (decimals < 3 && (step / unit * pow(10, decimals)) % 1 > 1e-6) {
    decimals++;
  }
  return NumberFormat.decimalPatternDigits(
        locale: 'id_ID',
        decimalDigits: decimals,
      ).format(value / unit) +
      word;
}

/// "23 Des"
String formatDayMonth(DateTime date) =>
    DateFormat('d MMM', 'id_ID').format(date);

/// "Januari" for a period that is that month, or else null.
String? monthOf(DateTime start) =>
    start.day == 1 ? DateFormat('MMMM', 'id_ID').format(start) : null;

/// "Des 2026"
String formatMonthYear(DateTime date) =>
    DateFormat('MMM yyyy', 'id_ID').format(date);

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
