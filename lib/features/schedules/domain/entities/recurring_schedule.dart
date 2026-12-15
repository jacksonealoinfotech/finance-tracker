import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';

enum ScheduleType implements CodedEnum {
  income('income'),
  expense('expense');

  ScheduleType(this.code);

  @override
  final String code;
}

/// Salary is always income; EMI, rent, subscriptions and insurance are always
/// expenses; other can be both.
enum ScheduleCategory implements CodedEnum {
  salary('salary'),
  emi('emi'),
  rent('rent'),
  subscription('subscription'),
  insurance('insurance'),
  other('other');

  ScheduleCategory(this.code);

  @override
  final String code;
}

enum ScheduleFrequency implements CodedEnum {
  daily('daily'),
  weekly('weekly'),
  monthly('monthly'),
  yearly('yearly');

  ScheduleFrequency(this.code);

  @override
  final String code;
}

/// The details of a recurring payment that the user enters.
class RecurringScheduleDraft extends Equatable {
  const RecurringScheduleDraft({
    required this.name,
    required this.type,
    required this.category,
    required this.amountMinor,
    required this.accountId,
    required this.frequency,
    required this.startDate,
    this.categoryId,
    this.incomeSourceId,
    this.memberId,
    this.endDate,
    this.dueDay,
    this.expectedStartDay,
    this.expectedEndDay,
    this.totalInstallments,
    this.installmentsPaidBefore = 0,
    this.intervalCount = 1,
    this.lenderName,
    this.reminderDaysBefore = 1,
    this.reminderEnabled = true,
    this.notes,
  });

  final String name;
  final ScheduleType type;
  final ScheduleCategory category;
  final int amountMinor;
  final String accountId;

  /// The category for the resulting transactions. When `null`, a default
  /// category that fits [category] is used.
  final String? categoryId;

  /// Only for income.
  final String? incomeSourceId;

  /// The family member that this belongs to; `null` for the user. The
  /// resulting transactions get the same member.
  final String? memberId;
  final ScheduleFrequency frequency;
  final CalendarDate startDate;

  /// Last possible day, included.
  final CalendarDate? endDate;

  /// Weekly: 1 (Monday) to 7. Monthly and yearly: day of the month; a month
  /// that is too short uses its last day. When `null`, the day of [startDate].
  final int? dueDay;

  /// The days between which a monthly payment, usually salary, is expected.
  /// The window may run into the next month, e.g. from 28 to 3. It takes the
  /// place of [dueDay].
  final int? expectedStartDay;
  final int? expectedEndDay;

  /// All installments of a loan, with [installmentsPaidBefore] included.
  final int? totalInstallments;

  /// Installments that were paid before the loan was added to the app. The
  /// first occurrence comes after these.
  final int installmentsPaidBefore;

  /// 3 with a monthly [frequency] means every three months.
  final int intervalCount;

  /// Only for loans.
  final String? lenderName;
  final int reminderDaysBefore;
  final bool reminderEnabled;
  final String? notes;

  /// What this costs or brings in during an average month.
  int get monthlyAmountMinor {
    final (times, months) = switch (frequency) {
      ScheduleFrequency.daily => (365, 12),
      ScheduleFrequency.weekly => (52, 12),
      ScheduleFrequency.monthly => (1, 1),
      ScheduleFrequency.yearly => (1, 12),
    };
    return (amountMinor * times / (months * intervalCount)).round();
  }

  @override
  List<Object?> get props => [
    name,
    type,
    category,
    amountMinor,
    accountId,
    categoryId,
    incomeSourceId,
    memberId,
    frequency,
    startDate,
    endDate,
    dueDay,
    expectedStartDay,
    expectedEndDay,
    totalInstallments,
    installmentsPaidBefore,
    intervalCount,
    lenderName,
    reminderDaysBefore,
    reminderEnabled,
    notes,
  ];
}

/// A saved recurring payment.
class RecurringSchedule extends RecurringScheduleDraft {
  const RecurringSchedule({
    required this.id,
    required super.name,
    required super.type,
    required super.category,
    required super.amountMinor,
    required super.accountId,
    required super.categoryId,
    required super.incomeSourceId,
    required super.memberId,
    required super.frequency,
    required super.startDate,
    required super.endDate,
    required super.dueDay,
    required super.expectedStartDay,
    required super.expectedEndDay,
    required super.totalInstallments,
    required super.installmentsPaidBefore,
    required super.intervalCount,
    required super.lenderName,
    required super.reminderDaysBefore,
    required super.reminderEnabled,
    required super.notes,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    ...super.props,
    id,
    isActive,
    createdAt,
    updatedAt,
  ];
}
