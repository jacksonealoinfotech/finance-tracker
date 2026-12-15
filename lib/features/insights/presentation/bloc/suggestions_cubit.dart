import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/usecases/usecase.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/accounts/domain/usecases/get_account_balances.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:finanace_tracker/features/insights/domain/repositories/insights_repository.dart';
import 'package:finanace_tracker/features/insights/domain/services/financial_advisor.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/expense_plan.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

typedef Suggestions = ({InsightsReport report, List<Suggestion> items});

@injectable
class SuggestionsCubit extends LoadCubit<Suggestions> {
  SuggestionsCubit(
    this._insights,
    this._schedules,
    this._getBalances,
    this._profiles,
  ) : super(_insights.changes);

  final InsightsRepository _insights;
  final RecurringScheduleRepository _schedules;
  final GetAccountBalances _getBalances;
  final ProfileRepository _profiles;

  @override
  Future<Result<Suggestions>> fetch() async {
    final today = CalendarDate.today();
    final report = await _insights.getReport(
      today: today,
      preferredCurrency:
          (_profiles.getProfile()?.currency ?? AppCurrency.inr).code,
    );
    final balances = await _getBalances(const NoParams());
    final loans = await _schedules.getExpensePlans(isEmi: true);
    final bills = await _schedules.getExpensePlans(isEmi: false);
    final due = await _schedules.getDuePayments(
      type: ScheduleType.expense,
      through: today,
      page: const PageRequest(limit: 100),
    );

    switch ((report, balances, loans, bills, due)) {
      case (
        Success(data: final report),
        Success(data: final balances),
        Success(data: final loans),
        Success(data: final bills),
        Success(data: final due),
      ):
        final currencyCode = report.currencyCode;
        List<ExpensePlan> running(List<ExpensePlan> plans) => [
          for (final plan in plans)
            if (plan.schedule.isActive &&
                !plan.isComplete &&
                plan.account.currencyCode == currencyCode)
              plan,
        ];
        final subscriptions = [
          for (final plan in running(bills))
            if (plan.schedule.category == ScheduleCategory.subscription) plan,
        ];
        return Result.success((
          report: report,
          items: FinancialAdvisor.suggest(report, (
            balanceMinor: balances.totalsByCurrency[currencyCode] ?? 0,
            overdueCount: due
                .where(
                  (payment) =>
                      payment.occurrence.status == OccurrenceStatus.overdue,
                )
                .length,
            monthlyLoansMinor: running(loans).monthlyTotal,
            subscriptionCount: subscriptions.length,
            monthlySubscriptionsMinor: subscriptions.monthlyTotal,
          )),
        ));
      case (FailureResult(:final failure), _, _, _, _) ||
          (_, FailureResult(:final failure), _, _, _) ||
          (_, _, FailureResult(:final failure), _, _) ||
          (_, _, _, FailureResult(:final failure), _) ||
          (_, _, _, _, FailureResult(:final failure)):
        return Result.failure(failure);
    }
  }
}
