import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/goals/domain/entities/savings_goal.dart';
import 'package:finanace_tracker/features/goals/domain/repositories/savings_goal_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

@injectable
class GoalsCubit extends LoadCubit<List<SavingsGoal>> {
  GoalsCubit(this._goals) : super(_goals.changes);

  final SavingsGoalRepository _goals;

  @override
  Future<Result<List<SavingsGoal>>> fetch() => _goals.getGoals();
}
