import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';

enum BudgetPeriod implements CodedEnum {
  weekly('weekly'),
  monthly('monthly'),
  yearly('yearly');

  BudgetPeriod(this.code);

  @override
  final String code;
}

/// The details of a budget that the user enters.
class BudgetDraft extends Equatable {
  const BudgetDraft({
    required this.name,
    required this.amountMinor,
    required this.period,
    required this.startDate,
    this.categoryId,
    this.endDate,
  });

  final String name;
  final int amountMinor;
  final BudgetPeriod period;
  final CalendarDate startDate;
  final CalendarDate? endDate;

  /// An expense category, or `null` for a budget over all spending.
  final String? categoryId;

  @override
  List<Object?> get props => [
    name,
    amountMinor,
    period,
    startDate,
    endDate,
    categoryId,
  ];
}

/// A saved budget.
class Budget extends BudgetDraft {
  const Budget({
    required this.id,
    required super.name,
    required super.amountMinor,
    required super.period,
    required super.startDate,
    required super.endDate,
    required super.categoryId,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    ...super.props,
    id,
    isActive,
    createdAt,
    updatedAt,
  ];
}

/// How far a budget is used when the user gets an alert.
enum BudgetAlertLevel implements CodedEnum {
  near('near'),
  over('over');

  BudgetAlertLevel(this.code);

  @override
  final String code;
}

/// An alert about one budget in one month.
class BudgetAlert extends Equatable {
  const BudgetAlert({required this.budgetId, required this.level});

  final String budgetId;
  final BudgetAlertLevel level;

  @override
  List<Object?> get props => [budgetId, level];
}

/// How much of a budget is used in one month.
class BudgetProgress extends Equatable {
  const BudgetProgress({
    required this.budget,
    required this.spentMinor,
    this.categoryName,
    this.categoryIcon,
  });

  /// From this share on, a budget is close to its limit.
  static const warningPercent = 80;

  final Budget budget;
  final int spentMinor;

  /// `null` for a budget over all spending.
  final String? categoryName;
  final String? categoryIcon;

  /// Negative when more was spent than planned.
  int get leftMinor => budget.amountMinor - spentMinor;

  double get progress => spentMinor / budget.amountMinor;

  bool get isOverLimit => leftMinor < 0;

  bool get isNearLimit =>
      !isOverLimit && spentMinor * 100 >= budget.amountMinor * warningPercent;

  /// The alerts that apply now, the most serious one last.
  List<BudgetAlert> get alerts => [
    if (isNearLimit || isOverLimit)
      BudgetAlert(budgetId: budget.id, level: BudgetAlertLevel.near),
    if (isOverLimit)
      BudgetAlert(budgetId: budget.id, level: BudgetAlertLevel.over),
  ];

  @override
  List<Object?> get props => [budget, spentMinor, categoryName, categoryIcon];
}
