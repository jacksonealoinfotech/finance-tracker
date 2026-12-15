import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/widgets.dart';

extension BudgetProgressLabels on BudgetProgress {
  String get title => categoryName ?? 'All spending';

  /// What is left, e.g. `₹100.00 over the limit`. Call only inside `build`.
  String status(BuildContext context) => isOverLimit
      ? '${context.money(-leftMinor)} over the limit'
      : isNearLimit
      ? 'Close to the limit, ${context.money(leftMinor)} left'
      : '${context.money(leftMinor)} left';
}
