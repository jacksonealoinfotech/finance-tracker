import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';

/// An EMI or recurring expense, with what was paid and what comes next.
class ExpensePlan extends Equatable {
  const ExpensePlan({
    required this.schedule,
    required this.account,
    required this.transactionCategory,
    required this.upcoming,
    required this.paidCount,
    required this.skippedCount,
    required this.openCount,
    required this.openAmountMinor,
  });

  final RecurringSchedule schedule;
  final Account account;

  /// The category of the resulting transactions.
  final TransactionCategory transactionCategory;

  /// The first few payments that are not confirmed, overdue ones included.
  final List<ScheduledOccurrence> upcoming;

  /// Payments recorded in the app.
  final int paidCount;
  final int skippedCount;

  /// Payments that exist and wait for the user.
  final int openCount;
  final int openAmountMinor;

  bool get isEmi => schedule.category == ScheduleCategory.emi;

  /// Installments of a loan that were paid, also before it was added.
  int get paidInstallments => schedule.installmentsPaidBefore + paidCount;

  /// `null` when there is no fixed number of installments. Counts those of a
  /// stopped loan too.
  int? get remainingInstallments => switch (schedule.totalInstallments) {
    final total? => total - paidInstallments - skippedCount,
    null => null,
  };

  bool get isComplete => remainingInstallments == 0;

  int get remainingAmountMinor => switch (remainingInstallments) {
    // Overdue installments keep the amount from before a change.
    final remaining? =>
      openAmountMinor + (remaining - openCount) * schedule.amountMinor,
    null => openAmountMinor,
  };

  /// From 0 to 1, for a loan.
  double get progress => switch (schedule.totalInstallments) {
    final total? => (total - remainingInstallments!) / total,
    null => 0,
  };

  @override
  List<Object?> get props => [
    schedule,
    account,
    transactionCategory,
    upcoming,
    paidCount,
    skippedCount,
    openCount,
    openAmountMinor,
  ];
}

extension ExpensePlanTotals on List<ExpensePlan> {
  /// Amounts in different currencies must not be added up.
  Map<String, List<ExpensePlan>> get byCurrency {
    final groups = <String, List<ExpensePlan>>{};
    for (final plan in this) {
      groups.putIfAbsent(plan.account.currencyCode, () => []).add(plan);
    }
    return groups;
  }

  int get monthlyTotal =>
      fold(0, (sum, plan) => sum + plan.schedule.monthlyAmountMinor);
}
