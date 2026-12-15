import 'package:finanace_tracker/features/debts/domain/repositories/debt_repository.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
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
  List<Debt> debts,
});

/// Payments that need attention: due or overdue, or close enough to the due
/// day for their reminder. Also this month's budgets that are close to their
/// limit or over it, and borrowed money that has to be paid back soon.
@injectable
class NotificationsCubit extends LoadCubit<Reminders> {
  NotificationsCubit(
    this._repository,
    this._budgets,
    this._profiles,
    this._debts,
  ) : super(_repository.changes);

  static const _daysAhead = 31;
  static const _debtDaysAhead = 7;

  final RecurringScheduleRepository _repository;
  final BudgetRepository _budgets;
  final ProfileRepository _profiles;
  final DebtRepository _debts;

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
    final debts = await _debts.getDebts(unpaidOnly: true);
    final lastDebtDay = today.addDays(_debtDaysAhead);
    return switch ((payments, budgets, debts)) {
      (
        Success(data: final payments),
        Success(data: final budgets),
        Success(data: final debts),
      ) =>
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
          debts: [
            for (final debt in debts)
              if (debt.dueDate case final date? when date <= lastDebtDay) debt,
          ],
        )),
      (FailureResult(:final failure), _, _) ||
      (_, FailureResult(:final failure), _) ||
      (_, _, FailureResult(:final failure)) => Result.failure(failure),
    };
  }

  static CalendarDate _remindFrom(DuePayment payment) =>
      payment.occurrence.scheduledDate.addDays(
        payment.type == ScheduleType.income
            ? 0
            : -(payment.reminderDaysBefore ?? 0),
      );
}
