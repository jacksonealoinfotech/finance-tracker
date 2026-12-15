import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';

abstract final class RecurringScheduleModel {
  static RecurringSchedule fromRow(Row row) => RecurringSchedule(
    id: row['id']! as String,
    name: row['name']! as String,
    type: ScheduleType.values.byCode(row['schedule_type']! as String),
    category: ScheduleCategory.values.byCode(
      row['schedule_category']! as String,
    ),
    amountMinor: row['amount_minor']! as int,
    accountId: row['account_id']! as String,
    categoryId: row['category_id'] as String?,
    incomeSourceId: row['income_source_id'] as String?,
    memberId: row['member_id'] as String?,
    frequency: ScheduleFrequency.values.byCode(row['frequency']! as String),
    startDate: CalendarDate.parse(row['start_date']! as String),
    endDate: optionalDate(row['end_date']),
    dueDay: row['due_day'] as int?,
    expectedStartDay: row['expected_start_day'] as int?,
    expectedEndDay: row['expected_end_day'] as int?,
    totalInstallments: row['total_installments'] as int?,
    installmentsPaidBefore: row['installments_paid_before']! as int,
    intervalCount: row['interval_count']! as int,
    lenderName: row['lender_name'] as String?,
    reminderDaysBefore: row['reminder_days_before']! as int,
    reminderEnabled: row['reminder_enabled'] == 1,
    notes: row['notes'] as String?,
    isActive: row['is_active'] == 1,
    createdAt: DateTime.parse(row['created_at']! as String),
    updatedAt: DateTime.parse(row['updated_at']! as String),
  );

  static Row toRow(RecurringScheduleDraft draft) => {
    'name': draft.name.trim(),
    'schedule_type': draft.type.code,
    'schedule_category': draft.category.code,
    'amount_minor': draft.amountMinor,
    'account_id': draft.accountId,
    'category_id': draft.categoryId,
    'income_source_id': draft.incomeSourceId,
    'member_id': draft.memberId,
    'frequency': draft.frequency.code,
    'start_date': '${draft.startDate}',
    'end_date': draft.endDate?.toString(),
    'due_day': draft.dueDay,
    'expected_start_day': draft.expectedStartDay,
    'expected_end_day': draft.expectedEndDay,
    'total_installments': draft.totalInstallments,
    'installments_paid_before': draft.installmentsPaidBefore,
    'interval_count': draft.intervalCount,
    'lender_name': optionalText(draft.lenderName),
    'reminder_days_before': draft.reminderDaysBefore,
    'reminder_enabled': draft.reminderEnabled ? 1 : 0,
    'notes': optionalText(draft.notes),
  };
}
