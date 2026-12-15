import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';

extension TransactionTypeLabel on TransactionType {
  String get label => switch (this) {
    TransactionType.income => 'Income',
    TransactionType.expense => 'Expense',
    TransactionType.transfer => 'Transfer',
    TransactionType.debt => 'Debt',
  };
}
