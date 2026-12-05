import 'package:intl/intl.dart';

final NumberFormat _inrWhole = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

final NumberFormat _inrDecimal = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

/// Formats integer [paise] using Indian numbering (e.g. ₹1,23,456).
/// Displays two decimal places only when paise is non-zero or [forceDecimals] is true.
String formatInr(int paise, {bool forceDecimals = false}) {
  final isNegative = paise < 0;
  final absPaise = paise.abs();
  final rupees = absPaise / 100.0;
  final formatted = (forceDecimals || absPaise % 100 != 0)
      ? _inrDecimal.format(rupees)
      : _inrWhole.format(absPaise ~/ 100);
  return isNegative ? '-$formatted' : formatted;
}

/// Parses a user-entered rupee string (with optional commas or ₹) into integer paise.
/// Returns null if invalid or <= 0 (unless [allowZero] is true).
int? parseInrToPaise(String raw, {bool allowZero = false}) {
  final cleaned = raw.trim().replaceAll('₹', '').replaceAll(',', '').replaceAll(' ', '');
  if (cleaned.isEmpty) return null;
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(cleaned);
  if (match == null) return null;
  final whole = int.tryParse(match.group(1)!);
  if (whole == null || whole > 900000000000000) return null;
  final fracStr = (match.group(2) ?? '').padRight(2, '0');
  final frac = fracStr.isEmpty ? 0 : int.parse(fracStr);
  final total = whole * 100 + frac;
  if (!allowZero && total <= 0) return null;
  return total;
}

String greetingForHour(int hour) {
  if (hour >= 5 && hour < 12) return 'Good Morning!';
  if (hour >= 12 && hour < 17) return 'Good Afternoon!';
  return 'Good Evening!';
}

DateTime normalizeMonth(DateTime date) => DateTime(date.year, date.month, 1);

DateTime clampDayInMonth(int year, int month, int day) {
  final lastDay = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, day.clamp(1, lastDay));
}

/// Generates normalized first-of-month dates from [fromMonth] to [toMonth] inclusive.
List<DateTime> monthsBetween(DateTime fromMonth, DateTime toMonth) {
  final start = normalizeMonth(fromMonth);
  final end = normalizeMonth(toMonth);
  if (end.isBefore(start)) return const [];
  final result = <DateTime>[];
  var current = start;
  while (!current.isAfter(end)) {
    result.add(current);
    current = DateTime(current.year, current.month + 1, 1);
  }
  return result;
}
