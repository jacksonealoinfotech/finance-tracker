import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';

/// Something the user could improve, or is doing well. Holds only figures;
/// the page writes the text.
sealed class Suggestion extends Equatable {
  const Suggestion();

  /// Good news instead of something to improve.
  bool get isPositive => false;
}

/// EMIs or bills are past their due day.
class OverduePayments extends Suggestion {
  const OverduePayments(this.count);

  final int count;

  @override
  List<Object?> get props => [count];
}

/// More was spent than earned in the last finished month.
class SpentMoreThanEarned extends Suggestion {
  const SpentMoreThanEarned({required this.month, required this.amountMinor});

  final CalendarDate month;
  final int amountMinor;

  @override
  List<Object?> get props => [month, amountMinor];
}

/// Too little of the income is left.
class LowSavings extends Suggestion {
  const LowSavings({required this.percent, required this.monthlyCutMinor});

  final double percent;

  /// How much less to spend each month to reach the goal.
  final int monthlyCutMinor;

  @override
  List<Object?> get props => [percent, monthlyCutMinor];
}

class GoodSavings extends Suggestion {
  const GoodSavings(this.percent);

  final double percent;

  @override
  bool get isPositive => true;

  @override
  List<Object?> get props => [percent];
}

/// Loan installments take a large part of the income.
class HighLoanPayments extends Suggestion {
  const HighLoanPayments({required this.percent, required this.monthlyMinor});

  final double percent;
  final int monthlyMinor;

  @override
  List<Object?> get props => [percent, monthlyMinor];
}

/// This month's spending in a category has passed that of a whole usual month.
class CategoryAboveUsual extends Suggestion {
  const CategoryAboveUsual({
    required this.name,
    required this.iconKey,
    required this.currentMinor,
    required this.usualMinor,
  });

  final String name;
  final String iconKey;
  final int currentMinor;
  final int usualMinor;

  @override
  List<Object?> get props => [name, iconKey, currentMinor, usualMinor];
}

class SubscriptionCost extends Suggestion {
  const SubscriptionCost({required this.count, required this.yearlyMinor});

  final int count;
  final int yearlyMinor;

  @override
  List<Object?> get props => [count, yearlyMinor];
}

/// The balance would not last long without income.
class SmallReserve extends Suggestion {
  const SmallReserve({required this.months, required this.missingMinor});

  final double months;
  final int missingMinor;

  @override
  List<Object?> get props => [months, missingMinor];
}

class GoodReserve extends Suggestion {
  const GoodReserve(this.months);

  final double months;

  @override
  bool get isPositive => true;

  @override
  List<Object?> get props => [months];
}

/// What the advisor knows besides the recorded transactions. All amounts are
/// in the currency of the report.
typedef MoneySituation = ({
  int balanceMinor,
  int overdueCount,
  int monthlyLoansMinor,
  int subscriptionCount,
  int monthlySubscriptionsMinor,
});

/// Fixed rules that turn the figures into suggestions, most urgent first.
///
/// Averages use finished months only, because a running month looks too good
/// before the bills and too bad before the salary.
abstract final class FinancialAdvisor {
  /// Percentage of the income that the user should keep.
  static const savingsGoal = 20;

  /// Loans above this percentage of the income are a warning sign.
  static const loanLimit = 40;

  /// Months of spending that the balance should cover.
  static const reserveMonths = 3;

  /// A category has to be this much above usual, and at least this percentage
  /// of all spending, to be worth mentioning.
  static const _aboveUsualPercent = 10;
  static const _minimumSharePercent = 5;
  static const _maxCategories = 2;

  static List<Suggestion> suggest(
    InsightsReport report,
    MoneySituation situation,
  ) {
    final months = report.recentFullMonths;
    final income = _average(months.map((month) => month.incomeMinor));
    final expense = _average(months.map((month) => month.expenseMinor));

    final suggestions = [
      if (situation.overdueCount > 0) OverduePayments(situation.overdueCount),
      if (_lastMonth(report, months) case final last?
          when last.incomeMinor > 0 && last.savedMinor < 0)
        SpentMoreThanEarned(month: last.month, amountMinor: -last.savedMinor),
      if (income > 0) ...[
        if (situation.monthlyLoansMinor * 100 > income * loanLimit)
          HighLoanPayments(
            percent: situation.monthlyLoansMinor * 100 / income,
            monthlyMinor: situation.monthlyLoansMinor,
          ),
        _savings(income, expense),
      ],
      ..._categories(report, months, expense),
      if (expense > 0) _reserve(situation.balanceMinor, expense),
      // One subscription is hardly worth a review.
      if (situation.subscriptionCount > 1)
        SubscriptionCost(
          count: situation.subscriptionCount,
          yearlyMinor: situation.monthlySubscriptionsMinor * 12,
        ),
    ];
    return [
      ...suggestions.where((suggestion) => !suggestion.isPositive),
      ...suggestions.where((suggestion) => suggestion.isPositive),
    ];
  }

  static int _average(Iterable<int> amounts) => amounts.isEmpty
      ? 0
      : (amounts.reduce((a, b) => a + b) / amounts.length).round();

  /// The month before this one, unless it has no useful data.
  static MonthlySummary? _lastMonth(
    InsightsReport report,
    List<MonthlySummary> fullMonths,
  ) {
    final today = report.today;
    final month = CalendarDate(today.year, today.month - 1, 1);
    return fullMonths.where((full) => full.month == month).firstOrNull;
  }

  static Suggestion _savings(int income, int expense) {
    final saved = income - expense;
    final percent = saved * 100 / income;
    return percent >= savingsGoal
        ? GoodSavings(percent)
        : LowSavings(
            percent: percent,
            monthlyCutMinor: (income * savingsGoal / 100).ceil() - saved,
          );
  }

  static Suggestion _reserve(int balance, int expense) {
    final months = balance / expense;
    return months >= reserveMonths
        ? GoodReserve(months)
        : SmallReserve(
            months: months < 0 ? 0 : months,
            missingMinor: expense * reserveMonths - balance,
          );
  }

  static Iterable<Suggestion> _categories(
    InsightsReport report,
    List<MonthlySummary> months,
    int averageExpense,
  ) {
    if (months.isEmpty) return const [];
    final today = report.today;
    final current = report.everydaySpending(
      CalendarDate(today.year, today.month, 1),
    );
    final earlier = [
      for (final month in months) report.everydaySpending(month.month),
    ];

    final above = <CategoryAboveUsual>[];
    for (final MapEntry(key: id, value: category) in current.entries) {
      final usual = _average(
        earlier.map((month) => month[id]?.amountMinor ?? 0),
      );
      final amount = category.amountMinor;
      // Without earlier spending there is nothing usual to compare with.
      if (usual > 0 &&
          amount * 100 > usual * (100 + _aboveUsualPercent) &&
          amount * 100 >= averageExpense * _minimumSharePercent) {
        above.add(
          CategoryAboveUsual(
            name: category.name,
            iconKey: category.iconKey,
            currentMinor: amount,
            usualMinor: usual,
          ),
        );
      }
    }
    above.sort(
      (a, b) => (b.currentMinor - b.usualMinor).compareTo(
        a.currentMinor - a.usualMinor,
      ),
    );
    return above.take(_maxCategories);
  }
}
