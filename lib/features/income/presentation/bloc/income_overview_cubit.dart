import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/usecases/usecase.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/accounts/domain/usecases/get_account_balances.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:injectable/injectable.dart';

/// [expected] is not confirmed yet, with anything late from earlier months.
typedef IncomeOverview = ({
  CalendarDate today,
  Map<String, int> receivedByCurrency,
  List<DuePayment> expected,
});

/// Income of the current month.
@injectable
class IncomeOverviewCubit extends LoadCubit<IncomeOverview> {
  IncomeOverviewCubit(this._transactions, this._schedules, this._getBalances)
    : super(_transactions.changes);

  final TransactionRepository _transactions;
  final RecurringScheduleRepository _schedules;
  final GetAccountBalances _getBalances;

  @override
  Future<Result<IncomeOverview>> fetch() async {
    final today = CalendarDate.today();
    final monthEnd = CalendarDate(today.year, today.month + 1, 0);
    final accounts = await _getBalances(const NoParams());
    final expected = await _schedules.getDuePayments(
      type: ScheduleType.income,
      through: monthEnd,
    );

    switch ((accounts, expected)) {
      case (FailureResult(:final failure), _) ||
          (_, FailureResult(:final failure)):
        return Result.failure(failure);
      case (Success(data: final accounts), Success(data: final expected)):
        final received = <String, int>{};
        for (final currencyCode in accounts.totalsByCurrency.keys) {
          final totals = await _transactions.getTotals(
            from: CalendarDate(today.year, today.month, 1),
            to: monthEnd,
            currencyCode: currencyCode,
          );
          switch (totals) {
            case FailureResult(:final failure):
              return Result.failure(failure);
            case Success(:final data):
              received[currencyCode] = data.incomeMinor;
          }
        }
        return Result.success((
          today: today,
          receivedByCurrency: received,
          expected: expected,
        ));
    }
  }
}
