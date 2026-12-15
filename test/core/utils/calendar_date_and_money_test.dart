import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CalendarDate', () {
    test('clamps to the end of the month', () {
      expect('${CalendarDate.clamped(2026, 2, 31)}', '2026-02-28');
      expect('${CalendarDate.clamped(2028, 2, 31)}', '2028-02-29');
      expect('${CalendarDate.clamped(2026, 4, 31)}', '2026-04-30');
      expect('${CalendarDate.clamped(2026, 14, 31)}', '2027-02-28');
    });

    test('adds days across months and years', () {
      expect('${CalendarDate(2026, 12, 31).addDays(1)}', '2027-01-01');
      expect('${CalendarDate(2028, 3, 1).addDays(-1)}', '2028-02-29');
    });

    test('parses only days that exist', () {
      expect(CalendarDate.parse('2028-02-29'), CalendarDate(2028, 2, 29));
      for (final text in ['2026-02-29', '2026-1-1', '2026-01-01T00:00', '']) {
        expect(() => CalendarDate.parse(text), throwsFormatException);
      }
    });

    test('keeps the local day, whatever the time', () {
      expect(
        '${CalendarDate.fromDateTime(DateTime(2026, 1, 31, 23, 59))}',
        '2026-01-31',
      );
      expect(
        '${CalendarDate.fromDateTime(DateTime(2026, 1, 31, 0, 1))}',
        '2026-01-31',
      );
    });
  });

  test('MoneyParser is exact and rejects invalid amounts', () {
    expect(MoneyParser.tryParse('1,250.50'), 125050);
    expect(MoneyParser.tryParse('1250'), 125000);
    expect(MoneyParser.tryParse('0.5'), 50);
    // 0.29 * 100 is 28.999999999999996 with floating point.
    expect(MoneyParser.tryParse('0.29'), 29);
    expect(MoneyParser.tryParse('.5'), 50);
    expect(MoneyParser.tryParse('5.'), 500);
    expect(MoneyParser.format(125005), '1250.05');
    for (final text in ['', '.', 'abc', '1.234', '1.2.3']) {
      expect(MoneyParser.tryParse(text), isNull, reason: text);
    }
  });
}
