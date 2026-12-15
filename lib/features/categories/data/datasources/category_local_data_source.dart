import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/features/categories/data/models/category_model.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

@lazySingleton
class CategoryLocalDataSource extends LocalDataSource<TransactionCategory> {
  const CategoryLocalDataSource() : super(Tables.categories);

  @override
  TransactionCategory fromRow(Row row) => CategoryModel.fromRow(row);

  /// Another category with the same name, type and parent, if there is one.
  /// Upper and lower case count as the same.
  Future<TransactionCategory?> findSameName(
    DatabaseExecutor db,
    CategoryDraft draft, {
    String? exceptId,
  }) async {
    final matches = await find(
      db,
      where: [
        'name = ?',
        'type = ?',
        if (draft.parentId == null)
          'parent_category_id IS NULL'
        else
          'parent_category_id = ?',
        if (exceptId != null) 'id <> ?',
      ].join(' AND '),
      whereArgs: [
        draft.name.trim(),
        draft.type.code,
        ?draft.parentId,
        ?exceptId,
      ],
      limit: 1,
    );
    return matches.firstOrNull;
  }

  Future<CategoryUsage> getUsage(DatabaseExecutor db, String id) async {
    final rows = await db.rawQuery(
      '''
      SELECT
        (SELECT COUNT(*) FROM transactions
          WHERE category_id = ?1 AND deleted_at IS NULL) AS transactions,
        (SELECT COUNT(*) FROM recurring_schedules
          WHERE category_id = ?1) AS schedules,
        (SELECT COUNT(*) FROM budgets WHERE category_id = ?1) AS budgets
      ''',
      [id],
    );
    final row = rows.first;
    return CategoryUsage(
      transactionCount: row['transactions']! as int,
      scheduleCount: row['schedules']! as int,
      budgetCount: row['budgets']! as int,
    );
  }

  /// Gives all transactions, deleted ones included, and schedules of one
  /// category to another category of the same type.
  Future<void> moveRecords(
    DatabaseExecutor db, {
    required String fromId,
    required String toId,
  }) async {
    for (final table in [Tables.transactions, Tables.recurringSchedules]) {
      await db.update(
        table,
        {'category_id': toId, 'updated_at': utcTimestamp()},
        where: 'category_id = ?',
        whereArgs: [fromId],
      );
    }
  }

  Future<void> deleteBudgets(DatabaseExecutor db, String id) =>
      db.delete(Tables.budgets, where: 'category_id = ?', whereArgs: [id]);
}
