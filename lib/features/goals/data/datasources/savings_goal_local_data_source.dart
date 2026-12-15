import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/features/goals/data/models/savings_goal_model.dart';
import 'package:finanace_tracker/features/goals/domain/entities/savings_goal.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

@lazySingleton
class SavingsGoalLocalDataSource extends LocalDataSource<SavingsGoal> {
  const SavingsGoalLocalDataSource() : super(Tables.savingsGoals);

  @override
  SavingsGoal fromRow(Row row) => SavingsGoalModel.fromRow(row);

  /// Sets the saved amount to the sum of the contributions.
  Future<void> recalculate(DatabaseExecutor db, String goalId) => db.rawUpdate(
    '''
    UPDATE savings_goals
    SET updated_at = ?2, current_amount_minor = (
      SELECT COALESCE(SUM(amount_minor), 0)
      FROM savings_contributions WHERE goal_id = ?1
    )
    WHERE id = ?1
    ''',
    [goalId, utcTimestamp()],
  );
}

@lazySingleton
class SavingsContributionLocalDataSource
    extends LocalDataSource<SavingsContribution> {
  const SavingsContributionLocalDataSource()
    : super(Tables.savingsContributions);

  @override
  List<String> get insertTimestamps => const ['created_at'];

  @override
  SavingsContribution fromRow(Row row) =>
      SavingsGoalModel.contributionFromRow(row);
}
