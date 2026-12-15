import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/goals/data/datasources/savings_goal_local_data_source.dart';
import 'package:finanace_tracker/features/goals/data/models/savings_goal_model.dart';
import 'package:finanace_tracker/features/goals/domain/entities/savings_goal.dart';
import 'package:finanace_tracker/features/goals/domain/repositories/savings_goal_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: SavingsGoalRepository)
class SavingsGoalRepositoryImpl implements SavingsGoalRepository {
  SavingsGoalRepositoryImpl(this._database, this._goals, this._contributions);

  final AppDatabase _database;
  final SavingsGoalLocalDataSource _goals;
  final SavingsContributionLocalDataSource _contributions;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<SavingsGoal>> createGoal(
    SavingsGoalDraft draft, {
    int alreadySavedMinor = 0,
  }) => databaseCall(
    () => _database.transaction((txn) async {
      final id = await _goals.insert(txn, SavingsGoalModel.toRow(draft));
      if (alreadySavedMinor != 0) {
        await _contributions.insert(txn, {
          'goal_id': id,
          'amount_minor': alreadySavedMinor,
          'contribution_date': '${CalendarDate.today()}',
          'notes': 'Already saved',
        });
        await _goals.recalculate(txn, id);
      }
      return _goals.getById(txn, id);
    }),
  );

  @override
  Future<Result<SavingsGoal>> updateGoal(String id, SavingsGoalDraft draft) =>
      databaseCall(
        () => _database.transaction((txn) async {
          await _goals.update(txn, id, SavingsGoalModel.toRow(draft));
          return _goals.getById(txn, id);
        }),
      );

  @override
  Future<Result<void>> setGoalStatus(String id, SavingsGoalStatus status) =>
      databaseCall(
        () => _database.transaction(
          (txn) => _goals.update(txn, id, {'status': status.code}),
        ),
      );

  @override
  Future<Result<void>> deleteGoal(String id) => databaseCall(
    () => _database.transaction((txn) => _goals.delete(txn, id)),
  );

  @override
  Future<Result<SavingsGoal>> getGoal(String id) =>
      databaseCall(() async => _goals.getById(await _database.connection, id));

  @override
  Future<Result<List<SavingsGoal>>> getGoals({SavingsGoalStatus? status}) =>
      databaseCall(
        () async => _goals.find(
          await _database.connection,
          where: status == null ? null : 'status = ?',
          whereArgs: [?status?.code],
          orderBy: 'created_at DESC, id',
        ),
      );

  @override
  Future<Result<SavingsGoal>> addContribution({
    required String goalId,
    required int amountMinor,
    required CalendarDate date,
    String? notes,
  }) => databaseCall(
    () => _database.transaction((txn) async {
      final goal = await _goals.getById(txn, goalId);
      if (goal.status != SavingsGoalStatus.active) {
        throw const ValidationException(
          message: 'Money can only be added to an active goal.',
        );
      }
      await _contributions.insert(txn, {
        'goal_id': goalId,
        'amount_minor': amountMinor,
        'contribution_date': '$date',
        'notes': optionalText(notes),
      });
      await _goals.recalculate(txn, goalId);
      return _goals.getById(txn, goalId);
    }),
  );

  @override
  Future<Result<SavingsGoal>> removeContribution(String id) => databaseCall(
    () => _database.transaction((txn) async {
      final contribution = await _contributions.getById(txn, id);
      await _contributions.delete(txn, id);
      await _goals.recalculate(txn, contribution.goalId);
      return _goals.getById(txn, contribution.goalId);
    }),
  );

  @override
  Future<Result<List<SavingsContribution>>> getContributions(String goalId) =>
      databaseCall(
        () async => _contributions.find(
          await _database.connection,
          where: 'goal_id = ?',
          whereArgs: [goalId],
          orderBy: 'contribution_date DESC, created_at DESC, id',
        ),
      );
}
