import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';

/// When one payment of a schedule is expected.
class PlannedOccurrence extends Equatable {
  const PlannedOccurrence({
    required this.periodKey,
    required this.installmentNumber,
    required this.date,
  });

  /// Names the day, week, month or year. There is one occurrence per period,
  /// so changing the due day moves a payment instead of adding a second one.
  final String periodKey;

  /// Counts from 1.
  final int installmentNumber;
  final CalendarDate date;

  @override
  List<Object?> get props => [periodKey, installmentNumber, date];
}

/// Works out the dates of a recurring schedule. It only uses calendar days, so
/// the result does not depend on the time zone.
abstract final class OccurrencePlanner {
  /// Every occurrence from the start of [schedule] up to [through], within its
  /// end date and number of installments.
  static List<PlannedOccurrence> plan(
    RecurringScheduleDraft schedule, {
    required CalendarDate through,
  }) {
    final endDate = schedule.endDate;
    final last = endDate != null && endDate < through ? endDate : through;
    final paidBefore = schedule.installmentsPaidBefore;
    final total = schedule.totalInstallments;
    final limit = total == null ? null : total - paidBefore;
    final planned = <PlannedOccurrence>[];

    for (var period = 0; limit == null || planned.length < limit; period++) {
      final date = _dateIn(schedule, period);
      if (date > last) break;
      // The first due day can fall before the start date.
      if (date < schedule.startDate) continue;
      planned.add(
        PlannedOccurrence(
          periodKey: _keyFor(schedule.frequency, date),
          installmentNumber: paidBefore + planned.length + 1,
          date: date,
        ),
      );
    }
    return planned;
  }

  /// The period of the first occurrence, or `null` if there is none.
  static String? firstPeriod(RecurringScheduleDraft schedule) {
    final start = schedule.startDate;
    // Even a yearly schedule has an occurrence within two years.
    final through = CalendarDate(start.year + 2, start.month, start.day);
    return plan(schedule, through: through).firstOrNull?.periodKey;
  }

  /// The last day on which a payment expected on [date] is still on time.
  static CalendarDate lastDayOnTime(
    RecurringScheduleDraft schedule,
    CalendarDate date,
  ) {
    final endDay = schedule.expectedEndDay;
    if (endDay == null) return date;
    final sameMonth = CalendarDate.clamped(date.year, date.month, endDay);
    return sameMonth >= date
        ? sameMonth
        : CalendarDate.clamped(date.year, date.month + 1, endDay);
  }

  static CalendarDate _dateIn(RecurringScheduleDraft schedule, int index) {
    final period = index * schedule.intervalCount;
    final start = schedule.startDate;
    final day = schedule.expectedStartDay ?? schedule.dueDay ?? start.day;

    return switch (schedule.frequency) {
      ScheduleFrequency.daily => start.addDays(period),
      ScheduleFrequency.weekly => _monday(
        start,
      ).addDays((schedule.dueDay ?? start.weekday) - 1 + period * 7),
      ScheduleFrequency.monthly => CalendarDate.clamped(
        start.year,
        start.month + period,
        day,
      ),
      ScheduleFrequency.yearly => CalendarDate.clamped(
        start.year + period,
        start.month,
        day,
      ),
    };
  }

  static String _keyFor(ScheduleFrequency frequency, CalendarDate date) =>
      switch (frequency) {
        ScheduleFrequency.daily => 'day-$date',
        ScheduleFrequency.weekly => 'week-${_monday(date)}',
        ScheduleFrequency.monthly => 'month-${'$date'.substring(0, 7)}',
        ScheduleFrequency.yearly => 'year-${date.year}',
      };

  static CalendarDate _monday(CalendarDate date) =>
      date.addDays(1 - date.weekday);
}
