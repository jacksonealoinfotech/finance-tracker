import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';

/// The details of borrowed money that the user enters.
class DebtDraft extends Equatable {
  const DebtDraft({
    required this.lenderName,
    required this.amountMinor,
    required this.borrowedOn,
    this.dueDate,
    this.memberId,
    this.notes,
  });

  final String lenderName;

  /// All that has to be paid back.
  final int amountMinor;
  final CalendarDate borrowedOn;

  /// The day by which it has to be paid back, if there is one.
  final CalendarDate? dueDate;

  /// The family member who borrowed it; `null` for the user.
  final String? memberId;
  final String? notes;

  @override
  List<Object?> get props => [
    lenderName,
    amountMinor,
    borrowedOn,
    dueDate,
    memberId,
    notes,
  ];
}

/// Borrowed money, and how much of it is paid back.
class Debt extends DebtDraft {
  const Debt({
    required this.id,
    required super.lenderName,
    required super.amountMinor,
    required super.borrowedOn,
    required super.dueDate,
    required super.memberId,
    required super.notes,
    required this.currencyCode,
    required this.paidMinor,
    required this.memberName,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String currencyCode;

  /// Always the sum of the payments; never more than [amountMinor].
  final int paidMinor;
  final String? memberName;
  final DateTime createdAt;
  final DateTime updatedAt;

  int get remainingMinor => amountMinor - paidMinor;
  double get progress => paidMinor / amountMinor;
  bool get isPaid => remainingMinor == 0;

  bool isOverdue(CalendarDate today) {
    final date = dueDate;
    return !isPaid && date != null && date < today;
  }

  @override
  List<Object?> get props => [
    ...super.props,
    id,
    currencyCode,
    paidMinor,
    memberName,
    createdAt,
    updatedAt,
  ];
}

/// Money that was paid back.
class DebtPayment extends Equatable {
  const DebtPayment({
    required this.id,
    required this.debtId,
    required this.amountMinor,
    required this.date,
    required this.transactionId,
    required this.accountName,
    required this.notes,
    required this.createdAt,
  });

  final String id;
  final String debtId;
  final int amountMinor;
  final CalendarDate date;

  /// Set when the money came from one of the accounts.
  final String? transactionId;
  final String? accountName;
  final String? notes;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    id,
    debtId,
    amountMinor,
    date,
    transactionId,
    accountName,
    notes,
    createdAt,
  ];
}

extension DebtTotals on Iterable<Debt> {
  /// What is left to pay by currency code. Different currencies cannot be
  /// added up.
  Map<String, ({int amount, int paid, int remaining})> get totalsByCurrency {
    final totals = <String, ({int amount, int paid, int remaining})>{};
    for (final debt in this) {
      final total =
          totals[debt.currencyCode] ?? (amount: 0, paid: 0, remaining: 0);
      totals[debt.currencyCode] = (
        amount: total.amount + debt.amountMinor,
        paid: total.paid + debt.paidMinor,
        remaining: total.remaining + debt.remainingMinor,
      );
    }
    return totals;
  }
}
