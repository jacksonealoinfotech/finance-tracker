import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/expense_plan.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// Either all EMIs or all other recurring expenses, stopped ones included.
@injectable
class ExpensePlansCubit extends LoadCubit<List<ExpensePlan>> {
  ExpensePlansCubit(this._repository, @factoryParam this._isEmi)
    : super(_repository.changes);

  final RecurringScheduleRepository _repository;
  final bool _isEmi;

  @override
  Future<Result<List<ExpensePlan>>> fetch() =>
      _repository.getExpensePlans(isEmi: _isEmi);
}
