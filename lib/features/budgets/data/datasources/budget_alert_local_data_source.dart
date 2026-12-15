import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

/// Which alerts were given. Deleting a budget deletes its alerts.
@lazySingleton
class BudgetAlertLocalDataSource {
  const BudgetAlertLocalDataSource();

  static String _monthStart(CalendarDate month) =>
      '${CalendarDate(month.year, month.month, 1)}';

  Future<Set<BudgetAlert>> getAll(
    DatabaseExecutor db,
    CalendarDate month,
  ) async {
    final rows = await db.query(
      Tables.budgetAlerts,
      where: 'month_start_date = ?',
      whereArgs: [_monthStart(month)],
    );
    return {
      for (final row in rows)
        BudgetAlert(
          budgetId: row['budget_id']! as String,
          level: BudgetAlertLevel.values.byCode(row['level']! as String),
        ),
    };
  }

  Future<void> add(
    DatabaseExecutor db,
    CalendarDate month,
    BudgetAlert alert,
  ) => db.insert(Tables.budgetAlerts, {
    'id': newId(),
    'budget_id': alert.budgetId,
    'month_start_date': _monthStart(month),
    'level': alert.level.code,
    'created_at': utcTimestamp(),
  }, conflictAlgorithm: ConflictAlgorithm.ignore);

  Future<void> remove(
    DatabaseExecutor db,
    CalendarDate month,
    BudgetAlert alert,
  ) => db.delete(
    Tables.budgetAlerts,
    where: 'budget_id = ? AND month_start_date = ? AND level = ?',
    whereArgs: [alert.budgetId, _monthStart(month), alert.level.code],
  );
}
