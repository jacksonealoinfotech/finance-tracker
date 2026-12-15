import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/expense_plan.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

typedef ScheduleHistory = ({ExpensePlan plan, List<ScheduledOccurrence> items});

/// Every payment of one EMI or recurring expense, earliest first.
@injectable
class ScheduleHistoryCubit extends LoadCubit<ScheduleHistory> {
  ScheduleHistoryCubit(this._repository, @factoryParam this._id)
    : super(_repository.changes);

  final RecurringScheduleRepository _repository;
  final String _id;

  @override
  Future<Result<ScheduleHistory>> fetch() async {
    final plan = await _repository.getExpensePlan(_id);
    final items = await _repository.getOccurrences(
      scheduleId: _id,
      page: const PageRequest(limit: 1000),
    );
    return switch ((plan, items)) {
      (Success(data: final plan), Success(data: final items)) => Result.success(
        (plan: plan, items: items),
      ),
      (FailureResult(:final failure), _) ||
      (_, FailureResult(:final failure)) => Result.failure(failure),
    };
  }
}
