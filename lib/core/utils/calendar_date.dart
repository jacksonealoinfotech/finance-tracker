import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// A day on the calendar, without a time or time zone.
///
/// Used for salary, EMI and transaction dates, so that a due date never moves
/// when the phone changes time zone or daylight saving starts.
@immutable
class CalendarDate implements Comparable<CalendarDate> {
  /// Out-of-range values roll over, as they do in [DateTime].
  CalendarDate(int year, int month, int day)
    : _value = DateTime.utc(year, month, day);

  /// The calendar day that [dateTime] shows, in its own time zone.
  CalendarDate.fromDateTime(DateTime dateTime)
    : this(dateTime.year, dateTime.month, dateTime.day);

  /// Today on this device.
  factory CalendarDate.today() => CalendarDate.fromDateTime(DateTime.now());

  /// Like the main constructor, but a day past the end of the month becomes
  /// the last day: day 31 in February gives the 28th or 29th.
  factory CalendarDate.clamped(int year, int month, int day) {
    final lastDay = DateTime.utc(year, month + 1, 0).day;
    return CalendarDate(year, month, math.min(day, lastDay));
  }

  /// Reads `YYYY-MM-DD`. Throws a [FormatException] for anything else,
  /// including days that do not exist.
  factory CalendarDate.parse(String text) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    if (match == null) throw FormatException('Invalid calendar date', text);
    final date = CalendarDate(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
    if (date.toString() != text) {
      throw FormatException('This day does not exist', text);
    }
    return date;
  }

  // Midnight UTC, which has no daylight saving, so day arithmetic is exact.
  final DateTime _value;

  int get year => _value.year;
  int get month => _value.month;
  int get day => _value.day;

  /// From 1 (Monday) to 7 (Sunday).
  int get weekday => _value.weekday;

  CalendarDate addDays(int days) => CalendarDate(year, month, day + days);

  /// Local midnight, for date pickers and formatting.
  DateTime toDateTime() => DateTime(year, month, day);

  bool operator <(CalendarDate other) => compareTo(other) < 0;
  bool operator <=(CalendarDate other) => compareTo(other) <= 0;
  bool operator >(CalendarDate other) => compareTo(other) > 0;
  bool operator >=(CalendarDate other) => compareTo(other) >= 0;

  @override
  int compareTo(CalendarDate other) => _value.compareTo(other._value);

  @override
  bool operator ==(Object other) =>
      other is CalendarDate && _value == other._value;

  @override
  int get hashCode => _value.hashCode;

  /// `YYYY-MM-DD`; sorts correctly as text.
  @override
  String toString() => _value.toIso8601String().substring(0, 10);
}
