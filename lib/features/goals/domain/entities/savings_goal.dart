import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';

enum SavingsGoalStatus implements CodedEnum {
  active('active'),
  completed('completed'),
  cancelled('cancelled');

  SavingsGoalStatus(this.code);

  @override
  final String code;
}

/// The details of a savings goal that the user enters.
class SavingsGoalDraft extends Equatable {
  const SavingsGoalDraft({
    required this.name,
    required this.targetAmountMinor,
    this.targetDate,
    this.description,
  });

  final String name;
  final int targetAmountMinor;
  final CalendarDate? targetDate;
  final String? description;

  @override
  List<Object?> get props => [name, targetAmountMinor, targetDate, description];
}

/// A saved savings goal.
class SavingsGoal extends SavingsGoalDraft {
  const SavingsGoal({
    required this.id,
    required super.name,
    required super.targetAmountMinor,
    required super.targetDate,
    required super.description,
    required this.currentAmountMinor,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Always the sum of the contributions.
  final int currentAmountMinor;
  final SavingsGoalStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get progress => currentAmountMinor / targetAmountMinor;

  /// Zero when the target is reached or passed.
  int get remainingMinor => math.max(0, targetAmountMinor - currentAmountMinor);

  bool get isReached => remainingMinor == 0;

  bool isOverdue(CalendarDate today) {
    final date = targetDate;
    return !isReached && date != null && date < today;
  }

  /// What to save each month to reach the target in time. `null` when there
  /// is no target date, it has passed, or the target is reached.
  int? monthlyAmountNeeded(CalendarDate today) {
    final date = targetDate;
    if (date == null || date < today || isReached) return null;
    final months =
        (date.year - today.year) * 12 +
        (date.month - today.month) +
        (date.day > today.day ? 1 : 0);
    return (remainingMinor / math.max(1, months)).ceil();
  }

  @override
  List<Object?> get props => [
    ...super.props,
    id,
    currentAmountMinor,
    status,
    createdAt,
    updatedAt,
  ];
}

/// Money put towards a goal.
class SavingsContribution extends Equatable {
  const SavingsContribution({
    required this.id,
    required this.goalId,
    required this.amountMinor,
    required this.date,
    required this.notes,
    required this.createdAt,
  });

  final String id;
  final String goalId;
  final int amountMinor;
  final CalendarDate date;
  final String? notes;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, goalId, amountMinor, date, notes, createdAt];
}
