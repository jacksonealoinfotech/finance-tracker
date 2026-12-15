import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/schedules/data/datasources/occurrence_local_data_source.dart';
import 'package:finanace_tracker/features/schedules/data/datasources/recurring_schedule_local_data_source.dart';
import 'package:finanace_tracker/features/schedules/data/models/recurring_schedule_model.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/services/occurrence_planner.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart' hide DatabaseException;

/// Saves schedules together with their occurrences.
///
/// Call it inside a database transaction. That way a repository can save a
/// schedule and other records, such as an income source, all or nothing.
@lazySingleton
class RecurringScheduleWriter {
  RecurringScheduleWriter(
    this._schedules,
    this._occurrences, {
    @ignoreParam this.today = CalendarDate.today,
  });

  /// How far ahead occurrences are created. A fixed number of installments is
  /// created at once instead, so that the whole loan is visible.
  static const _daysAhead = 365;
  static const int _daysAheadForInstallments = 365 * 50;

  final RecurringScheduleLocalDataSource _schedules;
  final OccurrenceLocalDataSource _occurrences;
  final CalendarDate Function() today;

  Future<RecurringSchedule> create(
    DatabaseExecutor txn,
    RecurringScheduleDraft draft,
  ) async {
    _checkInstallments(draft);
    final id = await _schedules.insert(
      txn,
      RecurringScheduleModel.toRow(draft),
    );
    final schedule = await _schedules.getById(txn, id);
    await refresh(txn, schedule);
    return schedule;
  }

  Future<RecurringSchedule> update(
    DatabaseExecutor txn,
    String id,
    RecurringScheduleDraft draft,
  ) async {
    _checkInstallments(draft);
    final current = await _schedules.getById(txn, id);
    final settled = await _occurrences.lastSettledInstallment(txn, id);
    // Any of these gives the existing installments different numbers.
    final isRenumbered =
        draft.startDate != current.startDate ||
        draft.frequency != current.frequency ||
        draft.intervalCount != current.intervalCount ||
        draft.installmentsPaidBefore != current.installmentsPaidBefore ||
        OccurrencePlanner.firstPeriod(draft) !=
            OccurrencePlanner.firstPeriod(current);
    if (settled > 0 && (isRenumbered || draft.type != current.type)) {
      throw const ValidationException(
        message:
            'The start, frequency and earlier installments cannot change '
            'after a payment. '
            'Stop this schedule and create a new one.',
      );
    }
    if (draft.totalInstallments case final total? when total < settled) {
      throw ValidationException(
        message: 'Installment $settled is already paid.',
      );
    }

    await _schedules.update(txn, id, RecurringScheduleModel.toRow(draft));
    final updated = await _schedules.getById(txn, id);
    if (isRenumbered) {
      await _occurrences.deleteUnsettled(txn, id);
    } else {
      await _occurrences.deletePendingFrom(txn, id, today());
      await _occurrences.deletePastEnd(txn, updated);
    }
    if (updated.isActive) await refresh(txn, updated);
    return updated;
  }

  void _checkInstallments(RecurringScheduleDraft draft) {
    final total = draft.totalInstallments;
    if (total != null && draft.installmentsPaidBefore >= total) {
      throw const ValidationException(
        message: 'At least one installment must be left to pay.',
      );
    }
  }

  Future<void> setActive(
    DatabaseExecutor txn,
    String id, {
    required bool isActive,
  }) async {
    await _schedules.update(txn, id, {'is_active': isActive ? 1 : 0});
    if (isActive) {
      await refresh(txn, await _schedules.getById(txn, id));
    } else {
      await _occurrences.deletePendingFrom(txn, id, today());
    }
  }

  /// Fills in missing occurrences, then marks the late ones as overdue.
  Future<void> refresh(DatabaseExecutor db, RecurringSchedule schedule) async {
    final today = this.today();
    if (schedule.isActive) {
      await _occurrences.insertMissing(
        db,
        schedule,
        OccurrencePlanner.plan(
          schedule,
          through: today.addDays(
            schedule.totalInstallments == null
                ? _daysAhead
                : _daysAheadForInstallments,
          ),
        ),
      );
    }

    final past = await _occurrences.search(
      db,
      scheduleId: schedule.id,
      statuses: {OccurrenceStatus.pending},
      to: today.addDays(-1),
    );
    for (final occurrence in past) {
      final lastDay = OccurrencePlanner.lastDayOnTime(
        schedule,
        occurrence.scheduledDate,
      );
      if (lastDay < today) {
        await _occurrences.update(db, occurrence.id, {
          'status': OccurrenceStatus.overdue.code,
        });
      }
    }
  }
}
