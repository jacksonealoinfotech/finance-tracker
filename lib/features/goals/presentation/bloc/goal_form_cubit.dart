import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/goals/domain/entities/savings_goal.dart';
import 'package:finanace_tracker/features/goals/domain/repositories/savings_goal_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// The goal to edit, or `null` for a new one.
@injectable
class GoalFormCubit extends LoadCubit<SavingsGoal?> {
  GoalFormCubit(this._goals, @factoryParam this._goalId)
    : super(_goals.changes);

  final SavingsGoalRepository _goals;
  final String? _goalId;

  @override
  Future<Result<SavingsGoal?>> fetch() async => switch (_goalId) {
    final id? => await _goals.getGoal(id),
    null => const Result.success(null),
  };

  /// [alreadySavedMinor] is for a new goal only.
  Future<Result<SavingsGoal>> save(
    SavingsGoalDraft draft, {
    int alreadySavedMinor = 0,
  }) => finish(
    () => switch (_goalId) {
      final id? => _goals.updateGoal(id, draft),
      null => _goals.createGoal(draft, alreadySavedMinor: alreadySavedMinor),
    },
  );
}
