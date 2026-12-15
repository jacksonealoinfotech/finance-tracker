import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

@lazySingleton
class InsightsLocalDataSource {
  const InsightsLocalDataSource();

  /// Day of the first income or expense in each currency.
  Future<Map<String, CalendarDate>> firstDays(DatabaseExecutor db) async {
    final rows = await db.rawQuery('''
      SELECT a.currency_code, MIN(t.transaction_date) AS first_day
      FROM transactions t
      JOIN accounts a ON a.id = t.account_id
      WHERE t.deleted_at IS NULL AND t.type IN ('income', 'expense')
      GROUP BY a.currency_code
      ORDER BY a.currency_code
      ''');
    return {
      for (final row in rows)
        row['currency_code']! as String: CalendarDate.parse(
          row['first_day']! as String,
        ),
    };
  }

  Future<List<DailyRecord>> dailyRecords(
    DatabaseExecutor db, {
    required CalendarDate from,
    required CalendarDate to,
    required String currencyCode,
  }) async {
    final rows = await db.rawQuery(
      '''
      SELECT t.transaction_date, t.type,
        c.id AS category_id, c.name AS category_name, c.icon,
        s.name AS source_name,
        m.id AS member_id, m.name AS member_name,
        t.schedule_occurrence_id IS NOT NULL AS is_scheduled,
        SUM(t.amount_minor) AS total, COUNT(*) AS number
      FROM transactions t
      JOIN accounts a ON a.id = t.account_id
      JOIN categories c ON c.id = t.category_id
      LEFT JOIN income_sources s ON s.id = t.income_source_id
      LEFT JOIN family_members m ON m.id = t.member_id
      WHERE t.deleted_at IS NULL
        AND t.type IN ('income', 'expense')
        AND t.transaction_date BETWEEN ? AND ?
        AND a.currency_code = ?
      GROUP BY t.transaction_date, t.type, c.id, c.name, c.icon,
        s.id, s.name, m.id, m.name, t.schedule_occurrence_id IS NOT NULL
      ORDER BY t.transaction_date, c.name, s.name, m.name
      ''',
      ['$from', '$to', currencyCode],
    );
    return [
      for (final row in rows)
        DailyRecord(
          date: CalendarDate.parse(row['transaction_date']! as String),
          type: TransactionType.values.byCode(row['type']! as String),
          categoryId: row['category_id']! as String,
          categoryName: row['category_name']! as String,
          categoryIcon: row['icon']! as String,
          sourceName: row['source_name'] as String?,
          isScheduled: row['is_scheduled'] == 1,
          amountMinor: row['total']! as int,
          count: row['number']! as int,
          memberId: row['member_id'] as String?,
          memberName: row['member_name'] as String?,
        ),
    ];
  }
}
