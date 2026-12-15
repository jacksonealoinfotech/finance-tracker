import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';

abstract interface class BudgetRepository {
  /// Emits when stored data may have changed, so that screens can reload.
  Stream<void> get changes;

  /// Each category can have one active budget per period, and so can all
  /// spending together.
  Future<Result<Budget>> createBudget(BudgetDraft draft);

  Future<Result<Budget>> updateBudget(String id, BudgetDraft draft);

  Future<Result<void>> setBudgetActive(String id, {required bool isActive});

  /// Removes the limit only; transactions are not affected.
  Future<Result<void>> deleteBudget(String id);

  Future<Result<Budget>> getBudget(String id);

  /// Sorted by name.
  Future<Result<List<Budget>>> getBudgets({bool includeInactive = false});

  /// The active monthly budgets and what was spent in the month of [month].
  /// The budget over all spending comes first, then sorted by category.
  ///
  /// Counts expenses from accounts in [currencyCode] only. A category includes
  /// its subcategories.
  Future<Result<List<BudgetProgress>>> getMonthlyProgress({
    required CalendarDate month,
    required String currencyCode,
  });

  /// The alerts that were given in the month of [month].
  Future<Result<Set<BudgetAlert>>> getAlerts(CalendarDate month);

  /// Remembers the [added] alerts of that month and forgets the [removed] ones.
  Future<Result<void>> saveAlerts(
    CalendarDate month, {
    required Set<BudgetAlert> added,
    required Set<BudgetAlert> removed,
  });
}
