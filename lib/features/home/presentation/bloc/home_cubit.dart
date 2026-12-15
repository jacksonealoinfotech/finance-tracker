import 'package:finanace_tracker/features/debts/domain/repositories/debt_repository.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/usecases/usecase.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/accounts/domain/usecases/get_account_balances.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:injectable/injectable.dart';

/// Balance and this month's figures in one currency.
typedef CurrencySummary = ({
  String currencyCode,
  int balanceMinor,
  TransactionTotals month,
  List<CategoryTotal> expenses,
});

typedef HomeData = ({
  CalendarDate today,
  List<CurrencySummary> summaries,
  List<DuePayment> incomeToConfirm,
  List<DuePayment> payments,
  List<TransactionEntry> recent,

  /// Borrowed money that is not fully paid back, earliest due date first.
  List<Debt> debts,
});

@injectable
class HomeCubit extends LoadCubit<HomeData> {
  HomeCubit(this._transactions, this._schedules, this._getBalances, this._debts)
    : super(_transactions.changes);

  /// How far ahead payments are shown.
  static const daysAhead = 30;
  static const _rowCount = 5;

  final TransactionRepository _transactions;
  final RecurringScheduleRepository _schedules;
  final GetAccountBalances _getBalances;
  final DebtRepository _debts;

  /// Brings the payments up to date for today, then reloads.
  Future<void> refresh() async {
    final result = await _schedules.refreshOccurrences();
    // After a success, the change signal reloads this and every other screen.
    if (result.isFailure) await load();
  }

  @override
  Future<Result<HomeData>> fetch() async {
    final today = CalendarDate.today();
    const page = PageRequest(limit: _rowCount);
    final accounts = await _getBalances(const NoParams());
    final income = await _schedules.getDuePayments(
      type: ScheduleType.income,
      through: today,
      page: page,
    );
    final payments = await _schedules.getDuePayments(
      type: ScheduleType.expense,
      through: today.addDays(daysAhead),
      page: page,
    );
    final recent = await _transactions.getTransactions(page: page);
    final debts = await _debts.getDebts(unpaidOnly: true);

    switch ((accounts, income, payments, recent, debts)) {
      case (FailureResult(:final failure), _, _, _, _) ||
          (_, FailureResult(:final failure), _, _, _) ||
          (_, _, FailureResult(:final failure), _, _) ||
          (_, _, _, FailureResult(:final failure), _) ||
          (_, _, _, _, FailureResult(:final failure)):
        return Result.failure(failure);
      case (
        Success(data: final accounts),
        Success(data: final income),
        Success(data: final payments),
        Success(data: final recent),
        Success(data: final debts),
      ):
        final summaries = <CurrencySummary>[];
        for (final MapEntry(key: currencyCode, value: balance)
            in accounts.totalsByCurrency.entries) {
          switch (await _summary(today, currencyCode, balance)) {
            case FailureResult(:final failure):
              return Result.failure(failure);
            case Success(data: final summary):
              summaries.add(summary);
          }
        }
        return Result.success((
          today: today,
          summaries: summaries,
          incomeToConfirm: income,
          payments: payments,
          recent: recent,
          debts: debts,
        ));
    }
  }

  Future<Result<CurrencySummary>> _summary(
    CalendarDate today,
    String currencyCode,
    int balanceMinor,
  ) async {
    final from = CalendarDate(today.year, today.month, 1);
    final to = CalendarDate(today.year, today.month + 1, 0);
    final month = await _transactions.getTotals(
      from: from,
      to: to,
      currencyCode: currencyCode,
    );
    final expenses = await _transactions.getExpensesByCategory(
      from: from,
      to: to,
      currencyCode: currencyCode,
    );

    return switch ((month, expenses)) {
      (Success(data: final month), Success(data: final expenses)) =>
        Result.success((
          currencyCode: currencyCode,
          balanceMinor: balanceMinor,
          month: month,
          expenses: expenses,
        )),
      (FailureResult(:final failure), _) ||
      (_, FailureResult(:final failure)) => Result.failure(failure),
    };
  }
}
