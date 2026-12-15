import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';

abstract final class ScheduledOccurrenceModel {
  static ScheduledOccurrence fromRow(Row row) {
    final confirmedAt = row['confirmed_at'] as String?;

    return ScheduledOccurrence(
      id: row['id']! as String,
      scheduleId: row['schedule_id']! as String,
      occurrenceKey: row['occurrence_key']! as String,
      installmentNumber: row['installment_number'] as int?,
      scheduledDate: CalendarDate.parse(row['scheduled_date']! as String),
      expectedAmountMinor: row['expected_amount_minor']! as int,
      status: OccurrenceStatus.values.byCode(row['status']! as String),
      transactionId: row['transaction_id'] as String?,
      confirmedAt: confirmedAt == null ? null : DateTime.parse(confirmedAt),
      actualAmountMinor: row['actual_amount_minor'] as int?,
      actualDate: optionalDate(row['actual_transaction_date']),
      notes: row['notes'] as String?,
      createdAt: DateTime.parse(row['created_at']! as String),
      updatedAt: DateTime.parse(row['updated_at']! as String),
    );
  }
}
