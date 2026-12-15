import 'package:sqflite/sqflite.dart';
import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/features/income/data/models/income_source_model.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class IncomeSourceLocalDataSource extends LocalDataSource<IncomeSource> {
  const IncomeSourceLocalDataSource() : super(Tables.incomeSources);

  @override
  IncomeSource fromRow(Row row) => IncomeSourceModel.fromRow(row);

  /// Whether a transaction, even a deleted one, came from this source.
  Future<bool> isInUse(DatabaseExecutor db, String id) async {
    final rows = await db.query(
      Tables.transactions,
      columns: ['id'],
      where: 'income_source_id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isNotEmpty;
  }
}
