import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';

enum OccurrenceStatus implements CodedEnum {
  /// Expected; nothing has been recorded yet.
  pending('pending'),

  /// Income that the user confirmed.
  confirmed('confirmed'),

  /// An expense that the user paid.
  paid('paid'),

  /// The user decided to leave this one out.
  skipped('skipped'),

  /// Not confirmed in time. It can still be confirmed.
  overdue('overdue'),
  cancelled('cancelled');

  OccurrenceStatus(this.code);

  @override
  final String code;

  /// Still waiting for the user.
  bool get isOpen => this == pending || this == overdue;
}

/// One expected payment of a recurring schedule.
class ScheduledOccurrence extends Equatable {
  const ScheduledOccurrence({
    required this.id,
    required this.scheduleId,
    required this.occurrenceKey,
    required this.installmentNumber,
    required this.scheduledDate,
    required this.expectedAmountMinor,
    required this.status,
    required this.transactionId,
    required this.confirmedAt,
    required this.actualAmountMinor,
    required this.actualDate,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String scheduleId;
  final String occurrenceKey;
  final int? installmentNumber;
  final CalendarDate scheduledDate;
  final int expectedAmountMinor;
  final OccurrenceStatus status;

  /// These four are set only when confirmed or paid.
  final String? transactionId;
  final DateTime? confirmedAt;
  final int? actualAmountMinor;
  final CalendarDate? actualDate;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    id,
    scheduleId,
    occurrenceKey,
    installmentNumber,
    scheduledDate,
    expectedAmountMinor,
    status,
    transactionId,
    confirmedAt,
    actualAmountMinor,
    actualDate,
    notes,
    createdAt,
    updatedAt,
  ];
}

/// A pending or overdue occurrence with what is needed to show it.
class DuePayment extends Equatable {
  const DuePayment({
    required this.occurrence,
    required this.name,
    required this.type,
    required this.category,
    required this.currencyCode,
    required this.accountName,
    required this.iconKey,
    required this.reminderDaysBefore,
  });

  final ScheduledOccurrence occurrence;
  final String name;
  final ScheduleType type;
  final ScheduleCategory category;
  final String currencyCode;
  final String accountName;

  /// Icon of the chosen category, if any.
  final String? iconKey;

  /// `null` when the reminder is off.
  final int? reminderDaysBefore;

  @override
  List<Object?> get props => [
    occurrence,
    name,
    type,
    category,
    currencyCode,
    accountName,
    iconKey,
    reminderDaysBefore,
  ];
}

extension DuePaymentTotals on Iterable<DuePayment> {
  /// Expected amounts by currency code. Different currencies cannot be added
  /// up.
  Map<String, int> get totalsByCurrency {
    final totals = <String, int>{};
    for (final payment in this) {
      totals[payment.currencyCode] =
          (totals[payment.currencyCode] ?? 0) +
          payment.occurrence.expectedAmountMinor;
    }
    return totals;
  }
}
