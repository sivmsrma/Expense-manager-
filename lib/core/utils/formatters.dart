import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final NumberFormat _wholeInr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _decimalInr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static String format(double amount) {
    final absVal = amount.abs();
    final isWhole = (absVal - absVal.truncateToDouble()).abs() < 0.005;
    final formatted = isWhole
        ? _wholeInr.format(absVal)
        : _decimalInr.format(absVal);
    return amount < 0 ? '-$formatted' : formatted;
  }

  static String formatCompact(double amount) {
    final absVal = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (absVal >= 10000000) {
      return '$sign₹${(absVal / 10000000).toStringAsFixed(1)}Cr';
    }
    if (absVal >= 100000) {
      return '$sign₹${(absVal / 100000).toStringAsFixed(1)}L';
    }
    if (absVal >= 1000) {
      final k = absVal / 1000;
      return '$sign₹${k >= 10 ? k.toStringAsFixed(0) : k.toStringAsFixed(1)}k';
    }
    return '$sign₹${absVal.toStringAsFixed(0)}';
  }
}

class DateFormatter {
  static final DateFormat _dayMonthYear = DateFormat('dd MMM yyyy');
  static final DateFormat _shortDateTime = DateFormat('dd MMM, hh:mm a');
  static final DateFormat _timeOnly = DateFormat('hh:mm a');
  static final DateFormat _monthShort = DateFormat('MMM');
  static final DateFormat _monthYear = DateFormat('MMMM yyyy');

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String formatGroupHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(date.year, date.month, date.day);

    if (target == today) return 'Today';
    if (target == yesterday) return 'Yesterday';
    return _dayMonthYear.format(date);
  }

  static String formatTransactionDate(DateTime date) {
    final now = DateTime.now();
    if (isSameDay(date, now)) {
      return 'Today, ${_timeOnly.format(date)}';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (isSameDay(date, yesterday)) {
      return 'Yesterday, ${_timeOnly.format(date)}';
    }
    return _shortDateTime.format(date);
  }

  static String formatFullDate(DateTime date) => _dayMonthYear.format(date);

  static String formatMonthShort(DateTime date) => _monthShort.format(date);

  static String formatMonthYear(DateTime date) => _monthYear.format(date);
}

