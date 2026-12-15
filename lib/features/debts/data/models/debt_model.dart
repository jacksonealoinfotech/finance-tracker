import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';

abstract final class DebtModel {
  static Debt fromRow(Row row) => Debt(
    id: row['id']! as String,
    lenderName: row['lender_name']! as String,
    amountMinor: row['amount_minor']! as int,
    currencyCode: row['currency_code']! as String,
    borrowedOn: CalendarDate.parse(row['borrowed_date']! as String),
    dueDate: optionalDate(row['due_date']),
    memberId: row['member_id'] as String?,
    memberName: row['member_name'] as String?,
    notes: row['notes'] as String?,
    paidMinor: row['paid_minor']! as int,
    createdAt: DateTime.parse(row['created_at']! as String),
    updatedAt: DateTime.parse(row['updated_at']! as String),
  );

  static Row toRow(DebtDraft draft) => {
    'lender_name': draft.lenderName.trim(),
    'amount_minor': draft.amountMinor,
    'borrowed_date': '${draft.borrowedOn}',
    'due_date': draft.dueDate?.toString(),
    'member_id': draft.memberId,
    'notes': optionalText(draft.notes),
  };

  static DebtPayment paymentFromRow(Row row) => DebtPayment(
    id: row['id']! as String,
    debtId: row['debt_id']! as String,
    amountMinor: row['amount_minor']! as int,
    date: CalendarDate.parse(row['payment_date']! as String),
    transactionId: row['transaction_id'] as String?,
    accountName: row['account_name'] as String?,
    notes: row['notes'] as String?,
    createdAt: DateTime.parse(row['created_at']! as String),
  );

  /// What borrowed money or a payment is called in the list of transactions.
  static String description(TransferDirection direction, String lenderName) =>
      switch (direction) {
        TransferDirection.incoming => 'Borrowed from ${lenderName.trim()}',
        TransferDirection.outgoing => 'Paid back to ${lenderName.trim()}',
      };
}
