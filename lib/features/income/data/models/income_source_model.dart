import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';

abstract final class IncomeSourceModel {
  static IncomeSource fromRow(Row row) => IncomeSource(
    id: row['id']! as String,
    name: row['name']! as String,
    type: IncomeSourceType.values.byCode(row['source_type']! as String),
    description: row['description'] as String?,
    isRecurring: row['is_recurring'] == 1,
    defaultAmountMinor: row['default_amount_minor'] as int?,
    accountId: row['account_id'] as String?,
    memberId: row['member_id'] as String?,
    isActive: row['is_active'] == 1,
    createdAt: DateTime.parse(row['created_at']! as String),
    updatedAt: DateTime.parse(row['updated_at']! as String),
  );

  static Row toRow(IncomeSourceDraft draft) => {
    'name': draft.name.trim(),
    'source_type': draft.type.code,
    'description': optionalText(draft.description),
    'default_amount_minor': draft.defaultAmountMinor,
    'account_id': draft.accountId,
    'member_id': draft.memberId,
  };
}
