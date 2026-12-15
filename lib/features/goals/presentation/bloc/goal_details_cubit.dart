import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/goals/domain/entities/savings_goal.dart';
import 'package:finanace_tracker/features/goals/domain/repositories/savings_goal_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

typedef GoalDetails = ({
  CalendarDate today,
  SavingsGoal goal,
  List<SavingsContribution> contributions,
});

/// One goal with the money that was added to it.
@injectable
class GoalDetailsCubit extends LoadCubit<GoalDetails> {
  GoalDetailsCubit(this._goals, @factoryParam this._id) : super(_goals.changes);

  final SavingsGoalRepository _goals;
  final String _id;

  @override
  Future<Result<GoalDetails>> fetch() async {
    final goal = await _goals.getGoal(_id);
    final contributions = await _goals.getContributions(_id);
    return switch ((goal, contributions)) {
      (Success(data: final goal), Success(data: final contributions)) =>
        Result.success((
          today: CalendarDate.today(),
          goal: goal,
          contributions: contributions,
        )),
      (FailureResult(:final failure), _) ||
      (_, FailureResult(:final failure)) => Result.failure(failure),
    };
  }

  Future<Result<SavingsGoal>> addMoney({
    required int amountMinor,
    required CalendarDate date,
    String? notes,
  }) => _goals.addContribution(
    goalId: _id,
    amountMinor: amountMinor,
    date: date,
    notes: notes,
  );

  Future<Result<SavingsGoal>> removeMoney(String contributionId) =>
      _goals.removeContribution(contributionId);

  Future<Result<void>> setStatus(SavingsGoalStatus status) =>
      _goals.setGoalStatus(_id, status);

  Future<Result<void>> delete() => finish(() => _goals.deleteGoal(_id));
}
