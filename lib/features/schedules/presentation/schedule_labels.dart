import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/services/occurrence_planner.dart';
import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:flutter/widgets.dart';

extension ScheduleFrequencyLabel on ScheduleFrequency {
  String get label => switch (this) {
    ScheduleFrequency.daily => 'Every day',
    ScheduleFrequency.weekly => 'Every week',
    ScheduleFrequency.monthly => 'Every month',
    ScheduleFrequency.yearly => 'Every year',
  };
}

/// Icon for a schedule without a category of its own.
String scheduleIconKey(ScheduleType type, ScheduleCategory category) =>
    switch (category) {
      ScheduleCategory.emi => 'emi',
      ScheduleCategory.rent => 'rent',
      ScheduleCategory.subscription => 'subscriptions',
      ScheduleCategory.insurance => 'insurance',
      ScheduleCategory.salary => 'salary',
      ScheduleCategory.other => type == ScheduleType.income ? 'cash' : 'bills',
    };

/// `Every month` or `Every 3 months`.
String repeatLabel(ScheduleFrequency frequency, int interval) {
  if (interval == 1) return frequency.label;
  final unit = switch (frequency) {
    ScheduleFrequency.daily => 'days',
    ScheduleFrequency.weekly => 'weeks',
    ScheduleFrequency.monthly => 'months',
    ScheduleFrequency.yearly => 'years',
  };
  return 'Every $interval $unit';
}

/// [daysBefore] is `null` when the reminder is off.
String reminderLabel(int? daysBefore) => switch (daysBefore) {
  null => 'Off',
  0 => 'On the due day',
  1 => '1 day before',
  final days => '$days days before',
};

extension ScheduleLabels on RecurringSchedule {
  String get repeats => repeatLabel(frequency, intervalCount);

  /// One day, or the days between which the payment is expected. Call this
  /// only inside `build`.
  String expectedDates(BuildContext context, ScheduledOccurrence occurrence) {
    final first = occurrence.scheduledDate;
    final last = OccurrencePlanner.lastDayOnTime(this, first);
    final from = context.date(first.toDateTime());
    return first == last ? from : '$from – ${context.date(last.toDateTime())}';
  }
}
