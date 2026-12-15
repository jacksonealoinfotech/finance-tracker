import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';

enum AccountType implements CodedEnum {
  cash('cash'),
  bank('bank'),
  savings('savings'),
  creditCard('credit_card'),
  other('other');

  AccountType(this.code);

  @override
  final String code;
}

/// The details of an account that the user enters.
class AccountDraft extends Equatable {
  const AccountDraft({
    required this.name,
    required this.type,
    this.institutionName,
    this.lastFourDigits,
    this.openingBalanceMinor = 0,
    this.currencyCode = 'INR',
  });

  final String name;
  final AccountType type;
  final String? institutionName;
  final String? lastFourDigits;

  /// Negative when money was already owed, e.g. on a credit card.
  final int openingBalanceMinor;
  final String currencyCode;

  @override
  List<Object?> get props => [
    name,
    type,
    institutionName,
    lastFourDigits,
    openingBalanceMinor,
    currencyCode,
  ];
}

/// A saved account.
class Account extends AccountDraft {
  const Account({
    required this.id,
    required super.name,
    required super.type,
    required super.institutionName,
    required super.lastFourDigits,
    required super.openingBalanceMinor,
    required super.currencyCode,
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

/// How the balance of an account is made up.
class AccountSummary extends Equatable {
  const AccountSummary({
    required this.account,
    required this.incomeMinor,
    required this.expenseMinor,
    required this.transferInMinor,
    required this.transferOutMinor,
    required this.borrowedMinor,
    required this.repaidMinor,
    required this.isInUse,
  });

  final Account account;
  final int incomeMinor;
  final int expenseMinor;
  final int transferInMinor;
  final int transferOutMinor;

  /// Borrowed money that came in, and what was paid back from this account.
  final int borrowedMinor;
  final int repaidMinor;

  /// Other records refer to the account, so it can be hidden but not deleted.
  final bool isInUse;

  int get balanceMinor =>
      account.openingBalanceMinor +
      incomeMinor -
      expenseMinor +
      transferInMinor -
      transferOutMinor +
      borrowedMinor -
      repaidMinor;

  @override
  List<Object?> get props => [
    account,
    incomeMinor,
    expenseMinor,
    transferInMinor,
    transferOutMinor,
    borrowedMinor,
    repaidMinor,
    isInUse,
  ];
}
