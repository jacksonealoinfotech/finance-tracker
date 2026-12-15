import 'package:finanace_tracker/features/schedules/domain/entities/expense_plan.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';

/// Recurring payments and their individual occurrences.
///
/// An occurrence is only an expectation. It affects balances after the user
/// confirms it, which creates the actual transaction.
abstract interface class RecurringScheduleRepository {
  /// Emits after every saved change.
  Stream<void> get changes;

  /// Saves a schedule and creates its occurrences for the coming year.
  Future<Result<RecurringSchedule>> createSchedule(
    RecurringScheduleDraft draft,
  );

  /// Updates a schedule and its pending occurrences from today on.
  ///
  /// A new start or frequency replaces all its occurrences, so that is refused
  /// once a payment has been confirmed.
  Future<Result<RecurringSchedule>> updateSchedule(
    String id,
    RecurringScheduleDraft draft,
  );

  /// Stopping a schedule removes its pending occurrences from today on.
  /// Starting it again recreates them.
  Future<Result<void>> setScheduleActive(String id, {required bool isActive});

  /// Deletes a schedule and its open payments. Refused when a payment was
  /// recorded; stop the schedule instead.
  Future<Result<void>> deleteSchedule(String id);

  Future<Result<RecurringSchedule>> getSchedule(String id);

  /// An EMI or recurring expense with its progress.
  Future<Result<ExpensePlan>> getExpensePlan(String id);

  /// Either the EMIs or all other recurring expenses, stopped ones included.
  /// Sorted by name.
  Future<Result<List<ExpensePlan>>> getExpensePlans({required bool isEmi});

  /// Sorted by name.
  Future<Result<List<RecurringSchedule>>> getSchedules({
    ScheduleType? type,
    ScheduleCategory? category,
    bool includeInactive = false,
  });

  /// Creates occurrences that are missing for the coming year and marks late
  /// ones as overdue. Safe to run at any time; runs at every app start.
  Future<Result<void>> refreshOccurrences();

  Future<Result<ScheduledOccurrence>> getOccurrence(String id);

  /// Earliest first.
  Future<Result<List<ScheduledOccurrence>>> getOccurrences({
    String? scheduleId,
    Set<OccurrenceStatus>? statuses,
    CalendarDate? from,
    CalendarDate? to,
    PageRequest page = const PageRequest(),
  });

  /// Payments that the user has not confirmed, overdue ones included, up to and
  /// including [through]. Earliest first.
  Future<Result<List<DuePayment>>> getDuePayments({
    required CalendarDate through,
    ScheduleType? type,
    CalendarDate? from,
    PageRequest page = const PageRequest(),
  });

  /// Records that a salary arrived or an expense was paid: creates the
  /// transaction and links it. Works once, for a pending or overdue occurrence.
  ///
  /// Uses the expected amount, today and the schedule's account by default.
  Future<Result<ScheduledOccurrence>> confirmOccurrence(
    String id, {
    int? actualAmountMinor,
    CalendarDate? date,
    String? accountId,
    String? notes,
  });

  Future<Result<ScheduledOccurrence>> skipOccurrence(String id);

  Future<Result<ScheduledOccurrence>> cancelOccurrence(String id);

  /// Makes a skipped or cancelled occurrence pending again. To undo a confirmed
  /// one, delete its transaction.
  Future<Result<ScheduledOccurrence>> reopenOccurrence(String id);
}
