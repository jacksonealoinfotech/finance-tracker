import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/app_date_format.dart';
import 'package:intl/intl.dart';

/// Formatting utilities for dates, currency, and file byte sizes.
abstract final class Formatters {
  static final Map<AppDateFormat, DateFormat> _dates = {
    for (final format in AppDateFormat.values)
      format: DateFormat(format.pattern),
  };
  static final DateFormat _month = DateFormat('MMMM y');
  static final DateFormat _time = DateFormat('HH:mm');

  /// Formats date to `Oct 9, 2026`, or in another [format]. Screens use
  /// `context.date`, which knows the format that the user chose.
  static String formatDate(
    DateTime? date, {
    AppDateFormat format = AppDateFormat.monthFirst,
  }) => date == null ? '' : _dates[format]!.format(date);

  /// Formats the month of a date to `October 2026`.
  static String formatMonth(DateTime date) => _month.format(date);

  /// Formats date and time to `Oct 9, 2026 • 14:30`.
  static String formatDateTime(
    DateTime? date, {
    AppDateFormat format = AppDateFormat.monthFirst,
  }) => date == null
      ? ''
      : '${formatDate(date, format: format)} • ${_time.format(date)}';

  /// Formats an amount in paise/cents, e.g. `12345650` to `₹1,23,456.50`.
  /// Uses rupees when [currency] is null.
  static String formatCurrency(int minorUnits, {AppCurrency? currency}) {
    final selected = currency ?? AppCurrency.inr;
    return NumberFormat.currency(
      locale: selected.locale,
      symbol: selected.symbol,
      decimalDigits: 2,
    ).format(minorUnits / 100);
  }

  /// Formats raw byte count to readable metric string (`12.4 MB`).
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    var i = 0;
    double d = bytes.toDouble();
    while (d >= 1024 && i < suffixes.length - 1) {
      d /= 1024;
      i++;
    }
    return '${d.toStringAsFixed(1)} ${suffixes[i]}';
  }
}
