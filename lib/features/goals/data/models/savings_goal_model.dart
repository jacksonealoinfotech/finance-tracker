import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/goals/domain/entities/savings_goal.dart';

abstract final class SavingsGoalModel {
  static SavingsGoal fromRow(Row row) => SavingsGoal(
    id: row['id']! as String,
    name: row['name']! as String,
    targetAmountMinor: row['target_amount_minor']! as int,
    targetDate: optionalDate(row['target_date']),
    description: row['description'] as String?,
    currentAmountMinor: row['current_amount_minor']! as int,
    status: SavingsGoalStatus.values.byCode(row['status']! as String),
    createdAt: DateTime.parse(row['created_at']! as String),
    updatedAt: DateTime.parse(row['updated_at']! as String),
  );

  static Row toRow(SavingsGoalDraft draft) => {
    'name': draft.name.trim(),
    'target_amount_minor': draft.targetAmountMinor,
    'target_date': draft.targetDate?.toString(),
    'description': optionalText(draft.description),
  };

  static SavingsContribution contributionFromRow(Row row) =>
      SavingsContribution(
        id: row['id']! as String,
        goalId: row['goal_id']! as String,
        amountMinor: row['amount_minor']! as int,
        date: CalendarDate.parse(row['contribution_date']! as String),
        notes: row['notes'] as String?,
        createdAt: DateTime.parse(row['created_at']! as String),
      );
}
