import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/budgets/domain/repositories/budget_repository.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// The budget to edit, or `null` for a new one, and what it can apply to:
/// everything that has no monthly budget yet.
typedef BudgetFormData = ({
  Budget? budget,
  bool canLimitAllSpending,
  List<TransactionCategory> categories,
});

@injectable
class BudgetFormCubit extends LoadCubit<BudgetFormData> {
  BudgetFormCubit(
    this._budgets,
    this._categories,
    this._notifications,
    @factoryParam this._budgetId,
  ) : super(_budgets.changes);

  final BudgetRepository _budgets;
  final CategoryRepository _categories;
  final NotificationService _notifications;
  final String? _budgetId;

  @override
  Future<Result<BudgetFormData>> fetch() async {
    final Budget? budget;
    switch (_budgetId) {
      case null:
        budget = null;
      case final id:
        switch (await _budgets.getBudget(id)) {
          case FailureResult(:final failure):
            return Result.failure(failure);
          case Success(:final data):
            budget = data;
        }
    }
    final budgets = await _budgets.getBudgets();
    final categories = await _categories.getCategories(
      type: CategoryType.expense,
      includeInactive: true,
    );

    switch ((budgets, categories)) {
      case (FailureResult(:final failure), _) ||
          (_, FailureResult(:final failure)):
        return Result.failure(failure);
      case (Success(data: final budgets), Success(data: final categories)):
        final taken = {
          for (final other in budgets)
            if (other.period == BudgetPeriod.monthly && other.id != budget?.id)
              other.categoryId,
        };
        return Result.success((
          budget: budget,
          canLimitAllSpending: !taken.contains(null),
          categories: [
            for (final category in categories)
              if (!taken.contains(category.id) &&
                  // A hidden category stays available to its own budget.
                  (category.isActive || category.id == budget?.categoryId))
                category,
          ],
        ));
    }
  }

  /// Saves the budget, then asks for permission to show its alerts.
  Future<Result<Budget>> save(BudgetDraft draft) => finish(() async {
    final saved = await switch (_budgetId) {
      final id? => _budgets.updateBudget(id, draft),
      null => _budgets.createBudget(draft),
    };
    if (saved.isSuccess) await _notifications.requestPermission();
    return saved;
  });

  Future<Result<void>> delete(String id) =>
      finish(() => _budgets.deleteBudget(id));
}
