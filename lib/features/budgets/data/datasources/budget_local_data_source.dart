import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/features/budgets/data/models/budget_model.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class BudgetLocalDataSource extends LocalDataSource<Budget> {
  const BudgetLocalDataSource() : super(Tables.budgets);

  @override
  Budget fromRow(Row row) => BudgetModel.fromRow(row);
}
