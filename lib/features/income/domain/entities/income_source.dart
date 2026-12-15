import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';

enum IncomeSourceType implements CodedEnum {
  salary('salary'),
  project('project'),
  freelance('freelance'),
  business('business'),
  other('other');

  IncomeSourceType(this.code);

  @override
  final String code;

  /// The category of the resulting transactions.
  String get categoryId => switch (this) {
    salary => DefaultCategoryIds.salary,
    project => DefaultCategoryIds.projectIncome,
    freelance => DefaultCategoryIds.freelance,
    business => DefaultCategoryIds.business,
    other => DefaultCategoryIds.otherIncome,
  };
}

/// The details of an income source that the user enters.
class IncomeSourceDraft extends Equatable {
  const IncomeSourceDraft({
    required this.name,
    required this.type,
    this.description,
    this.defaultAmountMinor,
    this.accountId,
    this.memberId,
  });

  final String name;
  final IncomeSourceType type;
  final String? description;

  final int? defaultAmountMinor;

  /// The account that this income usually goes to.
  final String? accountId;

  /// The family member who earns this; `null` for the user.
  final String? memberId;

  @override
  List<Object?> get props => [
    name,
    type,
    description,
    defaultAmountMinor,
    accountId,
    memberId,
  ];
}

/// A saved income source.
class IncomeSource extends IncomeSourceDraft {
  const IncomeSource({
    required this.id,
    required super.name,
    required super.type,
    required super.description,
    required this.isRecurring,
    required super.defaultAmountMinor,
    required super.accountId,
    required super.memberId,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Has a schedule. False for one-time earnings, such as a single project.
  final bool isRecurring;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    ...super.props,
    id,
    isRecurring,
    isActive,
    createdAt,
    updatedAt,
  ];
}

/// When a repeating income is expected.
class IncomeScheduleDraft extends Equatable {
  const IncomeScheduleDraft({
    required this.frequency,
    required this.startDate,
    this.expectedStartDay,
    this.expectedEndDay,
    this.hasReminder = true,
  });

  final ScheduleFrequency frequency;

  /// Nothing is expected before this day.
  final CalendarDate startDate;

  /// Only for monthly income: the days between which it arrives. The window may
  /// end in the next month, e.g. from 28 to 3.
  final int? expectedStartDay;
  final int? expectedEndDay;

  /// Whether the phone reminds the user on the day it is expected.
  final bool hasReminder;

  @override
  List<Object?> get props => [
    frequency,
    startDate,
    expectedStartDay,
    expectedEndDay,
    hasReminder,
  ];
}

/// An income source with what is expected from it.
class IncomePlan extends Equatable {
  const IncomePlan({
    required this.source,
    required this.account,
    required this.schedule,
    required this.upcoming,
    required this.isInUse,
  });

  final IncomeSource source;
  final Account? account;

  /// `null` when the income does not repeat.
  final RecurringSchedule? schedule;

  /// The next few that are not confirmed yet, earliest first.
  final List<ScheduledOccurrence> upcoming;

  /// Income was recorded, so it can be hidden but not deleted.
  final bool isInUse;

  @override
  List<Object?> get props => [source, account, schedule, upcoming, isInUse];
}
