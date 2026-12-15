import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';

enum TransactionType implements CodedEnum {
  income('income'),
  expense('expense'),
  transfer('transfer'),

  /// Money that was borrowed or paid back. Neither income nor an expense.
  debt('debt');

  TransactionType(this.code);

  @override
  final String code;
}

/// Which side of a transfer a transaction is. For borrowed money, whether it
/// came in or was paid back.
enum TransferDirection implements CodedEnum {
  outgoing('out'),
  incoming('in');

  TransferDirection(this.code);

  @override
  final String code;
}

/// Income or an expense that the user enters.
class TransactionDraft extends Equatable {
  const TransactionDraft({
    required this.type,
    required this.accountId,
    required this.categoryId,
    required this.amountMinor,
    required this.description,
    required this.date,
    this.incomeSourceId,
    this.memberId,
    this.notes,
  }) : assert(
         type == TransactionType.income || type == TransactionType.expense,
         'Transfers and debts are saved in their own way',
       );

  final TransactionType type;
  final String accountId;

  /// A category of the same [type].
  final String categoryId;

  /// Always positive; [type] gives the direction.
  final int amountMinor;
  final String description;
  final CalendarDate date;

  /// Only for income.
  final String? incomeSourceId;

  /// The family member that this belongs to; `null` for the user.
  final String? memberId;
  final String? notes;

  @override
  List<Object?> get props => [
    type,
    accountId,
    categoryId,
    amountMinor,
    description,
    date,
    incomeSourceId,
    memberId,
    notes,
  ];
}

/// Money moved between two accounts with the same currency.
class TransferDraft extends Equatable {
  const TransferDraft({
    required this.fromAccountId,
    required this.toAccountId,
    required this.amountMinor,
    required this.date,
    this.description = 'Transfer',
    this.notes,
  });

  final String fromAccountId;
  final String toAccountId;
  final int amountMinor;
  final CalendarDate date;
  final String description;
  final String? notes;

  @override
  List<Object?> get props => [
    fromAccountId,
    toAccountId,
    amountMinor,
    date,
    description,
    notes,
  ];
}

/// A saved transaction. A transfer has two: one for each account.
class FinanceTransaction extends Equatable {
  const FinanceTransaction({
    required this.id,
    required this.accountId,
    required this.categoryId,
    required this.type,
    required this.amountMinor,
    required this.description,
    required this.date,
    required this.transferGroupId,
    required this.transferDirection,
    required this.incomeSourceId,
    required this.scheduleOccurrenceId,
    required this.memberId,
    required this.debtId,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String accountId;

  /// `null` only for transfers and debts.
  final String? categoryId;
  final TransactionType type;

  /// Always positive; see [signedAmountMinor].
  final int amountMinor;
  final String description;
  final CalendarDate date;

  /// Shared by both sides of a transfer.
  final String? transferGroupId;
  final TransferDirection? transferDirection;
  final String? incomeSourceId;

  /// Set when this came from confirming a scheduled payment.
  final String? scheduleOccurrenceId;

  /// The family member that this belongs to; `null` for the user.
  final String? memberId;

  /// Set when this is borrowed money or a payment for it.
  final String? debtId;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// The effect on the account balance.
  int get signedAmountMinor =>
      type == TransactionType.income ||
          transferDirection == TransferDirection.incoming
      ? amountMinor
      : -amountMinor;

  @override
  List<Object?> get props => [
    id,
    accountId,
    categoryId,
    type,
    amountMinor,
    description,
    date,
    transferGroupId,
    transferDirection,
    incomeSourceId,
    scheduleOccurrenceId,
    memberId,
    debtId,
    notes,
    createdAt,
    updatedAt,
  ];
}

/// A transaction with the names to show for it. A transfer is one entry: its
/// outgoing side, with the receiving account in [toAccountName].
class TransactionEntry extends Equatable {
  const TransactionEntry({
    required this.transaction,
    required this.accountName,
    required this.currencyCode,
    this.categoryName,
    this.categoryIcon,
    this.categoryColor,
    this.toAccountId,
    this.toAccountName,
    this.incomeSourceName,
    this.memberName,
  });

  final FinanceTransaction transaction;
  final String accountName;
  final String currencyCode;
  final String? categoryName;
  final String? categoryIcon;

  /// `#RRGGBB`.
  final String? categoryColor;
  final String? toAccountId;
  final String? toAccountName;
  final String? incomeSourceName;

  /// `null` when it belongs to the user.
  final String? memberName;

  @override
  List<Object?> get props => [
    transaction,
    accountName,
    currencyCode,
    categoryName,
    categoryIcon,
    categoryColor,
    toAccountId,
    toAccountName,
    incomeSourceName,
    memberName,
  ];
}

/// Both sides of a transfer.
class Transfer extends Equatable {
  const Transfer({required this.outgoing, required this.incoming});

  final FinanceTransaction outgoing;
  final FinanceTransaction incoming;

  String get groupId => outgoing.transferGroupId!;

  @override
  List<Object?> get props => [outgoing, incoming];
}

/// Which transactions to load. Every condition that is set must match.
class TransactionFilter extends Equatable {
  const TransactionFilter({
    this.accountId,
    this.categoryId,
    this.incomeSourceId,
    this.memberId,
    this.type,
    this.from,
    this.to,
    this.searchText,
  });

  final String? accountId;
  final String? categoryId;
  final String? incomeSourceId;

  /// A family member, or [selfMemberId] for what belongs to the user.
  final String? memberId;
  final TransactionType? type;

  /// First day, included.
  final CalendarDate? from;

  /// Last day, included.
  final CalendarDate? to;

  /// Looks in the description, notes, category, account and member names.
  final String? searchText;

  @override
  List<Object?> get props => [
    accountId,
    categoryId,
    incomeSourceId,
    memberId,
    type,
    from,
    to,
    searchText,
  ];
}

/// Income and expenses over a period, without transfers and debts.
class TransactionTotals extends Equatable {
  const TransactionTotals({
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final int incomeMinor;
  final int expenseMinor;

  int get netMinor => incomeMinor - expenseMinor;

  @override
  List<Object?> get props => [incomeMinor, expenseMinor];
}

/// Money moved by transfers over a period, for accounts in one currency.
class TransferTotals extends Equatable {
  const TransferTotals({
    required this.currencyCode,
    required this.inMinor,
    required this.outMinor,
  });

  final String currencyCode;
  final int inMinor;
  final int outMinor;

  @override
  List<Object?> get props => [currencyCode, inMinor, outMinor];
}

/// Spending in one category over a period.
class CategoryTotal extends Equatable {
  const CategoryTotal({
    required this.categoryId,
    required this.name,
    required this.icon,
    required this.color,
    required this.amountMinor,
  });

  final String categoryId;
  final String name;
  final String icon;

  /// `#RRGGBB`.
  final String color;
  final int amountMinor;

  @override
  List<Object?> get props => [categoryId, name, icon, color, amountMinor];
}
