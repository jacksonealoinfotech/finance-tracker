import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';

abstract final class AccountModel {
  static Account fromRow(Row row) => Account(
    id: row['id']! as String,
    name: row['name']! as String,
    type: AccountType.values.byCode(row['account_type']! as String),
    institutionName: row['institution_name'] as String?,
    lastFourDigits: row['account_number_last_four'] as String?,
    openingBalanceMinor: row['opening_balance_minor']! as int,
    currencyCode: row['currency_code']! as String,
    isActive: row['is_active'] == 1,
    createdAt: DateTime.parse(row['created_at']! as String),
    updatedAt: DateTime.parse(row['updated_at']! as String),
  );

  static Row toRow(AccountDraft draft) => {
    'name': draft.name.trim(),
    'account_type': draft.type.code,
    'institution_name': optionalText(draft.institutionName),
    'account_number_last_four': optionalText(draft.lastFourDigits),
    'opening_balance_minor': draft.openingBalanceMinor,
    'currency_code': draft.currencyCode,
  };
}
