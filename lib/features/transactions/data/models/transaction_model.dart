import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';

abstract final class TransactionModel {
  static FinanceTransaction fromRow(Row row) {
    final direction = row['transfer_direction'] as String?;

    return FinanceTransaction(
      id: row['id']! as String,
      accountId: row['account_id']! as String,
      categoryId: row['category_id'] as String?,
      type: TransactionType.values.byCode(row['type']! as String),
      amountMinor: row['amount_minor']! as int,
      description: row['description']! as String,
      date: CalendarDate.parse(row['transaction_date']! as String),
      transferGroupId: row['transfer_group_id'] as String?,
      transferDirection: direction == null
          ? null
          : TransferDirection.values.byCode(direction),
      incomeSourceId: row['income_source_id'] as String?,
      scheduleOccurrenceId: row['schedule_occurrence_id'] as String?,
      memberId: row['member_id'] as String?,
      debtId: row['debt_id'] as String?,
      notes: row['notes'] as String?,
      createdAt: DateTime.parse(row['created_at']! as String),
      updatedAt: DateTime.parse(row['updated_at']! as String),
    );
  }

  static TransactionEntry entryFromRow(Row row) => TransactionEntry(
    transaction: fromRow(row),
    accountName: row['account_name']! as String,
    currencyCode: row['currency_code']! as String,
    categoryName: row['category_name'] as String?,
    categoryIcon: row['category_icon'] as String?,
    categoryColor: row['category_color'] as String?,
    toAccountId: row['to_account_id'] as String?,
    toAccountName: row['to_account_name'] as String?,
    incomeSourceName: row['income_source_name'] as String?,
    memberName: row['member_name'] as String?,
  );

  static Row toRow(TransactionDraft draft) => {
    'type': draft.type.code,
    'account_id': draft.accountId,
    'category_id': draft.categoryId,
    'amount_minor': draft.amountMinor,
    'description': draft.description.trim(),
    'transaction_date': '${draft.date}',
    'income_source_id': draft.incomeSourceId,
    'member_id': draft.memberId,
    'notes': optionalText(draft.notes),
  };

  static Row transferToRow(TransferDraft draft, TransferDirection direction) =>
      {
        'type': TransactionType.transfer.code,
        'transfer_direction': direction.code,
        'account_id': switch (direction) {
          TransferDirection.outgoing => draft.fromAccountId,
          TransferDirection.incoming => draft.toAccountId,
        },
        'amount_minor': draft.amountMinor,
        'description': draft.description.trim(),
        'transaction_date': '${draft.date}',
        'notes': optionalText(draft.notes),
      };
}
