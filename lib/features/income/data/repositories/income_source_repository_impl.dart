import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/accounts/data/datasources/account_local_data_source.dart';
import 'package:finanace_tracker/features/schedules/data/datasources/occurrence_local_data_source.dart';
import 'package:finanace_tracker/features/schedules/data/datasources/recurring_schedule_local_data_source.dart';
import 'package:finanace_tracker/features/schedules/data/recurring_schedule_writer.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:sqflite/sqflite.dart' hide DatabaseException;
import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/income/data/datasources/income_source_local_data_source.dart';
import 'package:finanace_tracker/features/income/data/models/income_source_model.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/income/domain/repositories/income_source_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: IncomeSourceRepository)
class IncomeSourceRepositoryImpl implements IncomeSourceRepository {
  IncomeSourceRepositoryImpl(
    this._database,
    this._sources,
    this._accounts,
    this._schedules,
    this._occurrences,
    this._writer,
  );

  static const _upcomingCount = 4;

  final AppDatabase _database;
  final IncomeSourceLocalDataSource _sources;
  final AccountLocalDataSource _accounts;
  final RecurringScheduleLocalDataSource _schedules;
  final OccurrenceLocalDataSource _occurrences;
  final RecurringScheduleWriter _writer;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<IncomeSource>> createSource(
    IncomeSourceDraft draft, {
    IncomeScheduleDraft? schedule,
  }) => databaseCall(
    () => _database.transaction((txn) async {
      final id = await _sources.insert(txn, {
        ...IncomeSourceModel.toRow(draft),
        'is_recurring': schedule == null ? 0 : 1,
      });
      if (schedule != null) {
        await _writer.create(txn, _scheduleDraft(id, draft, schedule));
      }
      return _sources.getById(txn, id);
    }),
  );

  @override
  Future<Result<IncomeSource>> updateSource(
    String id,
    IncomeSourceDraft draft, {
    IncomeScheduleDraft? schedule,
  }) => databaseCall(
    () => _database.transaction((txn) async {
      await _sources.update(txn, id, {
        ...IncomeSourceModel.toRow(draft),
        'is_recurring': schedule == null ? 0 : 1,
      });

      final current = await _activeSchedule(txn, id);
      if (schedule == null) {
        await _stopSchedule(txn, id);
      } else if (current == null) {
        await _writer.create(txn, _scheduleDraft(id, draft, schedule));
      } else {
        await _writer.update(
          txn,
          current.id,
          _scheduleDraft(id, draft, schedule, current: current),
        );
      }
      return _sources.getById(txn, id);
    }),
  );

  /// [current] keeps the settings that are not part of an income source.
  RecurringScheduleDraft _scheduleDraft(
    String sourceId,
    IncomeSourceDraft source,
    IncomeScheduleDraft schedule, {
    RecurringSchedule? current,
  }) {
    final amountMinor = source.defaultAmountMinor;
    final accountId = source.accountId;
    if (amountMinor == null || accountId == null) {
      throw const ValidationException(
        message: 'Repeating income needs an amount and an account.',
      );
    }
    return RecurringScheduleDraft(
      name: source.name,
      type: ScheduleType.income,
      category: source.type == IncomeSourceType.salary
          ? ScheduleCategory.salary
          : ScheduleCategory.other,
      amountMinor: amountMinor,
      accountId: accountId,
      categoryId: source.type.categoryId,
      incomeSourceId: sourceId,
      memberId: source.memberId,
      frequency: schedule.frequency,
      startDate: schedule.startDate,
      endDate: current?.endDate,
      expectedStartDay: schedule.expectedStartDay,
      expectedEndDay: schedule.expectedEndDay,
      totalInstallments: current?.totalInstallments,
      reminderDaysBefore: current?.reminderDaysBefore ?? 1,
      reminderEnabled: schedule.hasReminder,
      notes: current?.notes,
    );
  }

  Future<RecurringSchedule?> _activeSchedule(
    DatabaseExecutor db,
    String sourceId,
  ) async {
    final schedules = await _schedules.find(
      db,
      where: 'income_source_id = ? AND is_active = 1',
      whereArgs: [sourceId],
    );
    return schedules.firstOrNull;
  }

  Future<void> _stopSchedule(DatabaseExecutor txn, String sourceId) async {
    final schedule = await _activeSchedule(txn, sourceId);
    if (schedule == null) return;
    await _writer.setActive(txn, schedule.id, isActive: false);
  }

  @override
  Future<Result<void>> setSourceActive(String id, {required bool isActive}) =>
      databaseCall(
        () => _database.transaction((txn) async {
          if (!isActive) await _stopSchedule(txn, id);
          await _sources.update(txn, id, {
            'is_active': isActive ? 1 : 0,
            'is_recurring': 0,
          });
        }),
      );

  @override
  Future<Result<void>> deleteSource(String id) => databaseCall(
    () => _database.transaction((txn) async {
      final schedules = await _schedules.find(
        txn,
        where: 'income_source_id = ?',
        whereArgs: [id],
      );
      for (final schedule in schedules) {
        await _occurrences.deleteUnsettled(txn, schedule.id);
        await _schedules.delete(txn, schedule.id);
      }
      await _sources.delete(txn, id);
    }),
  );

  @override
  Future<Result<IncomeSource>> getSource(String id) => databaseCall(
    () async => _sources.getById(await _database.connection, id),
  );

  @override
  Future<Result<List<IncomeSource>>> getSources({
    bool includeInactive = false,
  }) => databaseCall(
    () async => _sources.find(
      await _database.connection,
      where: includeInactive ? null : 'is_active = 1',
      orderBy: 'name COLLATE NOCASE, id',
    ),
  );

  @override
  Future<Result<IncomePlan>> getPlan(String id) => databaseCall(() async {
    final db = await _database.connection;
    return _plan(db, await _sources.getById(db, id));
  });

  @override
  Future<Result<List<IncomePlan>>> getPlans({bool includeInactive = false}) =>
      databaseCall(() async {
        final db = await _database.connection;
        final sources = await _sources.find(
          db,
          where: includeInactive ? null : 'is_active = 1',
          orderBy: 'name COLLATE NOCASE, id',
        );
        return [for (final source in sources) await _plan(db, source)];
      });

  Future<IncomePlan> _plan(DatabaseExecutor db, IncomeSource source) async {
    final schedule = await _activeSchedule(db, source.id);
    return IncomePlan(
      source: source,
      account: switch (source.accountId) {
        final id? => await _accounts.findById(db, id),
        null => null,
      },
      schedule: schedule,
      upcoming: schedule == null
          ? const []
          : await _occurrences.search(
              db,
              scheduleId: schedule.id,
              statuses: {OccurrenceStatus.pending, OccurrenceStatus.overdue},
              page: const PageRequest(limit: _upcomingCount),
            ),
      isInUse: await _sources.isInUse(db, source.id),
    );
  }
}
