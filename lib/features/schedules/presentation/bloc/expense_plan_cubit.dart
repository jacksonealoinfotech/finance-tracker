import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/expense_plan.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// One EMI or recurring expense.
@injectable
class ExpensePlanCubit extends LoadCubit<ExpensePlan> {
  ExpensePlanCubit(this._repository, @factoryParam this._id)
    : super(_repository.changes);

  final RecurringScheduleRepository _repository;
  final String _id;

  @override
  Future<Result<ExpensePlan>> fetch() => _repository.getExpensePlan(_id);

  Future<Result<void>> setActive({required bool isActive}) =>
      _repository.setScheduleActive(_id, isActive: isActive);

  Future<Result<void>> delete() =>
      finish(() => _repository.deleteSchedule(_id));
}
