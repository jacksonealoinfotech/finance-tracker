import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/budgets/domain/repositories/budget_repository.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

typedef MonthlyBudgets = ({
  CalendarDate month,
  String currencyCode,
  List<BudgetProgress> items,
});

/// The budgets with this month's spending, in the user's currency.
@injectable
class BudgetsCubit extends LoadCubit<MonthlyBudgets> {
  BudgetsCubit(this._budgets, this._profiles) : super(_budgets.changes);

  final BudgetRepository _budgets;
  final ProfileRepository _profiles;

  @override
  Future<Result<MonthlyBudgets>> fetch() async {
    final today = CalendarDate.today();
    final currencyCode =
        (_profiles.getProfile()?.currency ?? AppCurrency.inr).code;
    final result = await _budgets.getMonthlyProgress(
      month: today,
      currencyCode: currencyCode,
    );
    return switch (result) {
      Success(data: final items) => Result.success((
        month: today,
        currencyCode: currencyCode,
        items: items,
      )),
      FailureResult(:final failure) => Result.failure(failure),
    };
  }
}
