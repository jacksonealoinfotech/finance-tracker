import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/schedules/data/models/scheduled_occurrence_model.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/services/occurrence_planner.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

/// Occurrences of one schedule.
typedef OccurrenceCounts = ({
  int paid,
  int skipped,
  int open,
  int openAmountMinor,
});

@lazySingleton
class OccurrenceLocalDataSource extends LocalDataSource<ScheduledOccurrence> {
  const OccurrenceLocalDataSource() : super(Tables.scheduledOccurrences);

  @override
  ScheduledOccurrence fromRow(Row row) => ScheduledOccurrenceModel.fromRow(row);

  /// Adds the planned occurrences that do not exist yet.
  Future<void> insertMissing(
    DatabaseExecutor db,
    RecurringSchedule schedule,
    List<PlannedOccurrence> planned,
  ) async {
    final rows = await db.query(
      table,
      columns: ['occurrence_key'],
      where: 'schedule_id = ?',
      whereArgs: [schedule.id],
    );
    final existing = {for (final row in rows) row['occurrence_key']};
    final now = utcTimestamp();
    final batch = db.batch();
    for (final occurrence in planned) {
      final key = '${schedule.id}:${occurrence.periodKey}';
      if (existing.contains(key)) continue;
      batch.insert(table, {
        'id': newId(),
        'schedule_id': schedule.id,
        'occurrence_key': key,
        'installment_number': occurrence.installmentNumber,
        'scheduled_date': '${occurrence.date}',
        'expected_amount_minor': schedule.amountMinor,
        'status': OccurrenceStatus.pending.code,
        'created_at': now,
        'updated_at': now,
      });
    }
    await batch.commit(noResult: true);
  }

  /// Deletes pending occurrences from [day] on. They hold no financial record.
  Future<void> deletePendingFrom(
    DatabaseExecutor db,
    String scheduleId,
    CalendarDate day,
  ) => db.delete(
    table,
    where: "schedule_id = ? AND status = 'pending' AND scheduled_date >= ?",
    whereArgs: [scheduleId, '$day'],
  );

  /// Deletes every occurrence that has no transaction.
  Future<void> deleteUnsettled(DatabaseExecutor db, String scheduleId) =>
      db.delete(
        table,
        where: 'schedule_id = ? AND transaction_id IS NULL',
        whereArgs: [scheduleId],
      );

  /// Deletes occurrences past the end date or number of installments, except
  /// those with a transaction.
  Future<void> deletePastEnd(DatabaseExecutor db, RecurringSchedule schedule) =>
      db.delete(
        table,
        where:
            'schedule_id = ? AND transaction_id IS NULL '
            'AND (scheduled_date > ? OR installment_number > ?)',
        // A comparison with NULL matches nothing, so a missing limit is fine.
        whereArgs: [
          schedule.id,
          schedule.endDate?.toString(),
          schedule.totalInstallments,
        ],
      );

  /// The highest installment that the user has confirmed or paid, or 0.
  Future<int> lastSettledInstallment(
    DatabaseExecutor db,
    String scheduleId,
  ) async {
    final rows = await db.rawQuery(
      '''
      SELECT COALESCE(MAX(installment_number), 0) AS last
      FROM scheduled_occurrences
      WHERE schedule_id = ? AND transaction_id IS NOT NULL
      ''',
      [scheduleId],
    );
    return rows.first['last']! as int;
  }

  /// What is done and what is left of each schedule, by schedule id.
  Future<Map<String, OccurrenceCounts>> countsBySchedule(
    DatabaseExecutor db,
  ) async {
    final rows = await db.rawQuery('''
      SELECT schedule_id,
        SUM(transaction_id IS NOT NULL) AS paid,
        SUM(status IN ('skipped', 'cancelled')) AS skipped,
        SUM(status IN ('pending', 'overdue')) AS open,
        SUM(CASE WHEN status IN ('pending', 'overdue')
          THEN expected_amount_minor ELSE 0 END) AS open_amount
      FROM scheduled_occurrences
      GROUP BY schedule_id
      ''');
    return {
      for (final row in rows)
        row['schedule_id']! as String: (
          paid: row['paid']! as int,
          skipped: row['skipped']! as int,
          open: row['open']! as int,
          openAmountMinor: row['open_amount']! as int,
        ),
    };
  }

  /// Makes an occurrence pending again and forgets its transaction.
  Future<void> reopen(DatabaseExecutor db, String id) => update(db, id, {
    'status': OccurrenceStatus.pending.code,
    'transaction_id': null,
    'confirmed_at': null,
    'actual_amount_minor': null,
    'actual_transaction_date': null,
  });

  Future<List<ScheduledOccurrence>> search(
    DatabaseExecutor db, {
    String? scheduleId,
    Set<OccurrenceStatus>? statuses,
    CalendarDate? from,
    CalendarDate? to,
    PageRequest? page,
  }) {
    final conditions = [
      if (scheduleId != null) 'schedule_id = ?',
      if (statuses != null)
        'status IN (${List.filled(statuses.length, '?').join(', ')})',
      if (from != null) 'scheduled_date >= ?',
      if (to != null) 'scheduled_date <= ?',
    ];
    return find(
      db,
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: [
        ?scheduleId,
        ...?statuses?.map((status) => status.code),
        ?from?.toString(),
        ?to?.toString(),
      ],
      orderBy: 'scheduled_date, id',
      limit: page?.limit,
      offset: page?.offset,
    );
  }

  Future<List<DuePayment>> duePayments(
    DatabaseExecutor db,
    PageRequest page, {
    required CalendarDate through,
    ScheduleType? type,
    CalendarDate? from,
  }) async {
    final rows = await db.rawQuery(
      '''
      SELECT o.*, s.name, s.schedule_type, s.schedule_category,
        s.reminder_enabled, s.reminder_days_before,
        a.currency_code, a.name AS account_name, c.icon
      FROM scheduled_occurrences o
      JOIN recurring_schedules s ON s.id = o.schedule_id
      JOIN accounts a ON a.id = s.account_id
      LEFT JOIN categories c ON c.id = s.category_id
      WHERE o.status IN ('pending', 'overdue')
        AND (? IS NULL OR s.schedule_type = ?)
        AND (? IS NULL OR o.scheduled_date >= ?)
        AND o.scheduled_date <= ?
      ORDER BY o.scheduled_date, s.name, o.id
      LIMIT ? OFFSET ?
      ''',
      [
        type?.code,
        type?.code,
        from?.toString(),
        from?.toString(),
        '$through',
        page.limit,
        page.offset,
      ],
    );
    return [
      for (final row in rows)
        DuePayment(
          occurrence: fromRow(row),
          name: row['name']! as String,
          type: ScheduleType.values.byCode(row['schedule_type']! as String),
          category: ScheduleCategory.values.byCode(
            row['schedule_category']! as String,
          ),
          currencyCode: row['currency_code']! as String,
          accountName: row['account_name']! as String,
          iconKey: row['icon'] as String?,
          reminderDaysBefore: row['reminder_enabled'] == 1
              ? row['reminder_days_before']! as int
              : null,
        ),
    ];
  }
}
