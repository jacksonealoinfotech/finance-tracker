import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/goals/domain/entities/savings_goal.dart';

abstract interface class SavingsGoalRepository {
  /// Emits when stored data may have changed, so that screens can reload.
  Stream<void> get changes;

  /// [alreadySavedMinor] becomes the first contribution, dated today.
  Future<Result<SavingsGoal>> createGoal(
    SavingsGoalDraft draft, {
    int alreadySavedMinor = 0,
  });

  Future<Result<SavingsGoal>> updateGoal(String id, SavingsGoalDraft draft);

  Future<Result<void>> setGoalStatus(String id, SavingsGoalStatus status);

  /// Deletes a goal without contributions. Others must be cancelled.
  Future<Result<void>> deleteGoal(String id);

  Future<Result<SavingsGoal>> getGoal(String id);

  /// Newest first.
  Future<Result<List<SavingsGoal>>> getGoals({SavingsGoalStatus? status});

  /// Adds money to an active goal and returns the updated goal.
  Future<Result<SavingsGoal>> addContribution({
    required String goalId,
    required int amountMinor,
    required CalendarDate date,
    String? notes,
  });

  /// Removes a contribution and returns the updated goal.
  Future<Result<SavingsGoal>> removeContribution(String id);

  /// Newest first.
  Future<Result<List<SavingsContribution>>> getContributions(String goalId);
}
