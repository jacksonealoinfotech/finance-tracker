import 'package:finanace_tracker/features/accounts/data/datasources/account_local_data_source.dart';
import 'package:finanace_tracker/features/categories/data/datasources/category_local_data_source.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/expense_plan.dart';
import 'package:finanace_tracker/features/schedules/data/recurring_schedule_writer.dart';
import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/schedules/data/datasources/occurrence_local_data_source.dart';
import 'package:finanace_tracker/features/schedules/data/datasources/recurring_schedule_local_data_source.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/transactions/data/datasources/transaction_local_data_source.dart';
import 'package:finanace_tracker/features/transactions/data/models/transaction_model.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

@LazySingleton(as: RecurringScheduleRepository)
class RecurringScheduleRepositoryImpl implements RecurringScheduleRepository {
  RecurringScheduleRepositoryImpl(
    this._database,
    this._schedules,
    this._occurrences,
    this._transactions,
    this._accounts,
    this._categories,
    this._writer,
  );

  static const _upcomingCount = 4;

  final AppDatabase _database;
  final RecurringScheduleLocalDataSource _schedules;
  final OccurrenceLocalDataSource _occurrences;
  final TransactionLocalDataSource _transactions;
  final AccountLocalDataSource _accounts;
  final CategoryLocalDataSource _categories;
  final RecurringScheduleWriter _writer;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<RecurringSchedule>> createSchedule(
    RecurringScheduleDraft draft,
  ) => databaseCall(
    () => _database.transaction((txn) => _writer.create(txn, draft)),
  );

  @override
  Future<Result<RecurringSchedule>> updateSchedule(
    String id,
    RecurringScheduleDraft draft,
  ) => databaseCall(
    () => _database.transaction((txn) => _writer.update(txn, id, draft)),
  );

  @override
  Future<Result<void>> setScheduleActive(String id, {required bool isActive}) =>
      databaseCall(
        () => _database.transaction(
          (txn) => _writer.setActive(txn, id, isActive: isActive),
        ),
      );

  @override
  Future<Result<void>> deleteSchedule(String id) => databaseCall(
    () => _database.transaction((txn) async {
      await _occurrences.deleteUnsettled(txn, id);
      await _schedules.delete(txn, id);
    }),
  );

  @override
  Future<Result<ExpensePlan>> getExpensePlan(String id) =>
      databaseCall(() async {
        final db = await _database.connection;
        final schedule = await _schedules.getById(db, id);
        if (schedule.type != ScheduleType.expense) {
          throw const NotFoundException();
        }
        return (await _plans(db, [schedule])).single;
      });

  @override
  Future<Result<List<ExpensePlan>>> getExpensePlans({required bool isEmi}) =>
      databaseCall(() async {
        final db = await _database.connection;
        final schedules = await _schedules.find(
          db,
          where:
              "schedule_type = 'expense' "
              "AND schedule_category ${isEmi ? '=' : '<>'} 'emi'",
          orderBy: 'name COLLATE NOCASE, id',
        );
        return _plans(db, schedules);
      });

  Future<List<ExpensePlan>> _plans(
    DatabaseExecutor db,
    List<RecurringSchedule> schedules,
  ) async {
    final counts = await _occurrences.countsBySchedule(db);
    return [
      for (final schedule in schedules)
        ExpensePlan(
          schedule: schedule,
          account: await _accounts.getById(db, schedule.accountId),
          transactionCategory: await _categories.getById(
            db,
            schedule.categoryId ?? _defaultCategory(schedule),
          ),
          upcoming: await _occurrences.search(
            db,
            scheduleId: schedule.id,
            statuses: {OccurrenceStatus.pending, OccurrenceStatus.overdue},
            page: const PageRequest(limit: _upcomingCount),
          ),
          paidCount: counts[schedule.id]?.paid ?? 0,
          skippedCount: counts[schedule.id]?.skipped ?? 0,
          openCount: counts[schedule.id]?.open ?? 0,
          openAmountMinor: counts[schedule.id]?.openAmountMinor ?? 0,
        ),
    ];
  }

  @override
  Future<Result<RecurringSchedule>> getSchedule(String id) => databaseCall(
    () async => _schedules.getById(await _database.connection, id),
  );

  @override
  Future<Result<List<RecurringSchedule>>> getSchedules({
    ScheduleType? type,
    ScheduleCategory? category,
    bool includeInactive = false,
  }) => databaseCall(() async {
    final conditions = [
      if (type != null) 'schedule_type = ?',
      if (category != null) 'schedule_category = ?',
      if (!includeInactive) 'is_active = 1',
    ];
    return _schedules.find(
      await _database.connection,
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: [?type?.code, ?category?.code],
      orderBy: 'name COLLATE NOCASE, id',
    );
  });

  @override
  Future<Result<void>> refreshOccurrences() => databaseCall(
    () => _database.transaction((txn) async {
      for (final schedule in await _schedules.find(txn)) {
        await _writer.refresh(txn, schedule);
      }
    }),
  );

  @override
  Future<Result<ScheduledOccurrence>> getOccurrence(String id) => databaseCall(
    () async => _occurrences.getById(await _database.connection, id),
  );

  @override
  Future<Result<List<ScheduledOccurrence>>> getOccurrences({
    String? scheduleId,
    Set<OccurrenceStatus>? statuses,
    CalendarDate? from,
    CalendarDate? to,
    PageRequest page = const PageRequest(),
  }) => databaseCall(
    () async => _occurrences.search(
      await _database.connection,
      scheduleId: scheduleId,
      statuses: statuses,
      from: from,
      to: to,
      page: page,
    ),
  );

  @override
  Future<Result<List<DuePayment>>> getDuePayments({
    required CalendarDate through,
    ScheduleType? type,
    CalendarDate? from,
    PageRequest page = const PageRequest(),
  }) => databaseCall(
    () async => _occurrences.duePayments(
      await _database.connection,
      page,
      through: through,
      type: type,
      from: from,
    ),
  );

  @override
  Future<Result<ScheduledOccurrence>> confirmOccurrence(
    String id, {
    int? actualAmountMinor,
    CalendarDate? date,
    String? accountId,
    String? notes,
  }) => databaseCall(
    () => _database.transaction((txn) async {
      final occurrence = await _getOpen(txn, id);
      final schedule = await _schedules.getById(txn, occurrence.scheduleId);
      final amount = actualAmountMinor ?? occurrence.expectedAmountMinor;
      final paidOn = date ?? _writer.today();
      if (paidOn > _writer.today()) {
        throw const ValidationException(
          message: 'A payment cannot be confirmed for a future date.',
        );
      }

      final isIncome = schedule.type == ScheduleType.income;
      final transactionId = await _transactions.insert(txn, {
        ...TransactionModel.toRow(
          TransactionDraft(
            type: isIncome ? TransactionType.income : TransactionType.expense,
            accountId: accountId ?? schedule.accountId,
            categoryId: schedule.categoryId ?? _defaultCategory(schedule),
            amountMinor: amount,
            description: schedule.name,
            date: paidOn,
            incomeSourceId: schedule.incomeSourceId,
            memberId: schedule.memberId,
            notes: notes,
          ),
        ),
        'schedule_occurrence_id': id,
      });
      await _occurrences.update(txn, id, {
        'status': isIncome
            ? OccurrenceStatus.confirmed.code
            : OccurrenceStatus.paid.code,
        'transaction_id': transactionId,
        'confirmed_at': utcTimestamp(),
        'actual_amount_minor': amount,
        'actual_transaction_date': '$paidOn',
        'notes': optionalText(notes) ?? occurrence.notes,
      });
      return _occurrences.getById(txn, id);
    }),
  );

  String _defaultCategory(RecurringSchedule schedule) =>
      switch (schedule.category) {
        ScheduleCategory.salary => DefaultCategoryIds.salary,
        ScheduleCategory.emi => DefaultCategoryIds.emi,
        ScheduleCategory.rent => DefaultCategoryIds.rent,
        ScheduleCategory.subscription => DefaultCategoryIds.subscriptions,
        ScheduleCategory.insurance => DefaultCategoryIds.insurance,
        ScheduleCategory.other =>
          schedule.type == ScheduleType.income
              ? DefaultCategoryIds.otherIncome
              : DefaultCategoryIds.otherExpenses,
      };

  @override
  Future<Result<ScheduledOccurrence>> skipOccurrence(String id) =>
      _close(id, OccurrenceStatus.skipped);

  @override
  Future<Result<ScheduledOccurrence>> cancelOccurrence(String id) =>
      _close(id, OccurrenceStatus.cancelled);

  Future<Result<ScheduledOccurrence>> _close(
    String id,
    OccurrenceStatus status,
  ) => databaseCall(
    () => _database.transaction((txn) async {
      await _getOpen(txn, id);
      await _occurrences.update(txn, id, {'status': status.code});
      return _occurrences.getById(txn, id);
    }),
  );

  @override
  Future<Result<ScheduledOccurrence>> reopenOccurrence(String id) =>
      databaseCall(
        () => _database.transaction((txn) async {
          final occurrence = await _occurrences.getById(txn, id);
          if (occurrence.status != OccurrenceStatus.skipped &&
              occurrence.status != OccurrenceStatus.cancelled) {
            throw const ValidationException(
              message: 'Only a skipped or cancelled payment can be reopened.',
            );
          }
          await _occurrences.reopen(txn, id);
          await _writer.refresh(
            txn,
            await _schedules.getById(txn, occurrence.scheduleId),
          );
          return _occurrences.getById(txn, id);
        }),
      );

  Future<ScheduledOccurrence> _getOpen(DatabaseExecutor db, String id) async {
    final occurrence = await _occurrences.getById(db, id);
    if (!occurrence.status.isOpen) {
      throw ValidationException(
        message: 'This payment is already ${occurrence.status.code}.',
      );
    }
    return occurrence;
  }
}
