import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';

enum ReportKind { monthly, yearly }

/// One calendar month or year.
class ReportPeriod extends Equatable {
  /// The month or year that [date] is in.
  ReportPeriod.containing(this.kind, CalendarDate date)
    : first = CalendarDate(
        date.year,
        kind == ReportKind.monthly ? date.month : 1,
        1,
      );

  final ReportKind kind;
  final CalendarDate first;

  bool get isMonthly => kind == ReportKind.monthly;

  CalendarDate get last => isMonthly
      ? CalendarDate(first.year, first.month + 1, 0)
      : CalendarDate(first.year, 12, 31);

  /// The period that is [by] months or years later.
  ReportPeriod moved(int by) => ReportPeriod.containing(
    kind,
    isMonthly
        ? CalendarDate(first.year, first.month + by, 1)
        : CalendarDate(first.year + by, 1, 1),
  );

  /// `2026-12` or `2026`.
  String get code => '$first'.substring(0, isMonthly ? 7 : 4);

  @override
  List<Object?> get props => [kind, first];
}

/// Recorded income and expenses of one period in one currency, without
/// transfers and payments that are not confirmed.
class FinancialReport {
  const FinancialReport({
    required this.period,
    required this.today,
    required this.currencyCode,
    required this.currencies,
    required this.firstDay,
    required this.records,
  });

  final ReportPeriod period;
  final CalendarDate today;
  final String currencyCode;

  /// Every currency with income or expenses, in any period.
  final List<String> currencies;

  /// Day of the first income or expense in [currencyCode].
  final CalendarDate? firstDay;
  final List<DailyRecord> records;

  bool get isEmpty => records.isEmpty;

  bool get hasPrevious => switch (firstDay) {
    final day? => day < period.first,
    null => false,
  };

  bool get hasNext => period.last < today;

  int _total(TransactionType type, [CalendarDate? month]) => records
      .where(
        (record) =>
            record.type == type &&
            (month == null || record.date.month == month.month),
      )
      .fold(0, (sum, record) => sum + record.amountMinor);

  int get incomeMinor => _total(TransactionType.income);
  int get expenseMinor => _total(TransactionType.expense);
  int get savedMinor => incomeMinor - expenseMinor;

  /// The months of a yearly report that have income or expenses.
  List<MonthlySummary> get months => [
    if (!period.isMonthly)
      for (var month = 1; month <= 12; month++)
        MonthlySummary(
          month: CalendarDate(period.first.year, month, 1),
          incomeMinor: _total(
            TransactionType.income,
            CalendarDate(period.first.year, month, 1),
          ),
          expenseMinor: _total(
            TransactionType.expense,
            CalendarDate(period.first.year, month, 1),
          ),
        ),
  ].where((month) => !month.isEmpty).toList();

  /// Totals by category, largest first. They add up to the total of [type].
  List<AmountShare> categories(TransactionType type) => _shares(
    type,
    keyOf: (record) => record.categoryId,
    labelOf: (record) => (record.categoryName, record.categoryIcon),
  );

  /// Totals by family member, largest first. They add up to the total of
  /// [type]. Empty when everything in the report belongs to the user.
  List<AmountShare> members(TransactionType type) =>
      records.every((record) => record.memberId == null)
      ? const []
      : _shares(
          type,
          keyOf: (record) => record.memberId ?? selfMemberId,
          labelOf: (record) => (record.memberName ?? selfMemberName, 'person'),
        );

  List<AmountShare> _shares(
    TransactionType type, {
    required String Function(DailyRecord record) keyOf,
    required (String name, String iconKey) Function(DailyRecord record) labelOf,
  }) {
    final groups = <String, List<DailyRecord>>{};
    for (final record in records) {
      if (record.type != type) continue;
      groups.putIfAbsent(keyOf(record), () => []).add(record);
    }
    return [
      for (final group in groups.values)
        AmountShare(
          name: labelOf(group.first).$1,
          iconKey: labelOf(group.first).$2,
          amountMinor: group.fold(0, (sum, item) => sum + item.amountMinor),
          count: group.fold(0, (sum, item) => sum + item.count),
        ),
    ]..sort((a, b) {
      final byAmount = b.amountMinor.compareTo(a.amountMinor);
      return byAmount != 0 ? byAmount : a.name.compareTo(b.name);
    });
  }
}
