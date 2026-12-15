import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/budgets/domain/repositories/budget_repository.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

typedef Reminders = ({
  CalendarDate today,
  List<DuePayment> payments,
  List<BudgetProgress> budgets,
});

/// Payments that need attention: due or overdue, or close enough to the due
/// day for their reminder. Also this month's budgets that are close to their
/// limit or over it.
@injectable
class NotificationsCubit extends LoadCubit<Reminders> {
  NotificationsCubit(this._repository, this._budgets, this._profiles)
    : super(_repository.changes);

  static const _daysAhead = 31;

  final RecurringScheduleRepository _repository;
  final BudgetRepository _budgets;
  final ProfileRepository _profiles;

  @override
  Future<Result<Reminders>> fetch() async {
    final today = CalendarDate.today();
    final payments = await _repository.getDuePayments(
      through: today.addDays(_daysAhead),
      page: const PageRequest(limit: 500),
    );
    final budgets = await _budgets.getMonthlyProgress(
      month: today,
      currencyCode: (_profiles.getProfile()?.currency ?? AppCurrency.inr).code,
    );
    return switch ((payments, budgets)) {
      (Success(data: final payments), Success(data: final budgets)) =>
        Result.success((
          today: today,
          payments: [
            for (final payment in payments)
              if (_remindFrom(payment) <= today) payment,
          ],
          budgets: [
            for (final item in budgets)
              if (item.alerts.isNotEmpty) item,
          ],
        )),
      (FailureResult(:final failure), _) ||
      (_, FailureResult(:final failure)) => Result.failure(failure),
    };
  }

  static CalendarDate _remindFrom(DuePayment payment) =>
      payment.occurrence.scheduledDate.addDays(
        payment.type == ScheduleType.income
            ? 0
            : -(payment.reminderDaysBefore ?? 0),
      );
}
