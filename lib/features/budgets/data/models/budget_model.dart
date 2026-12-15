import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';

abstract final class BudgetModel {
  static Budget fromRow(Row row) => Budget(
    id: row['id']! as String,
    name: row['name']! as String,
    amountMinor: row['amount_minor']! as int,
    period: BudgetPeriod.values.byCode(row['period']! as String),
    startDate: CalendarDate.parse(row['start_date']! as String),
    endDate: optionalDate(row['end_date']),
    categoryId: row['category_id'] as String?,
    isActive: row['is_active'] == 1,
    createdAt: DateTime.parse(row['created_at']! as String),
    updatedAt: DateTime.parse(row['updated_at']! as String),
  );

  static Row toRow(BudgetDraft draft) => {
    'name': draft.name.trim(),
    'amount_minor': draft.amountMinor,
    'period': draft.period.code,
    'start_date': '${draft.startDate}',
    'end_date': draft.endDate?.toString(),
    'category_id': draft.categoryId,
  };
}
