import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';

/// Income or expenses of one day that share a category, source and member.
class DailyRecord extends Equatable {
  const DailyRecord({
    required this.date,
    required this.type,
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.sourceName,
    required this.isScheduled,
    required this.amountMinor,
    required this.count,
    this.memberId,
    this.memberName,
  });

  final CalendarDate date;

  /// Never a transfer.
  final TransactionType type;
  final String categoryId;
  final String categoryName;
  final String categoryIcon;

  /// The income source, if one was chosen.
  final String? sourceName;

  /// Came from an EMI, recurring expense or expected income.
  final bool isScheduled;
  final int amountMinor;

  /// How many transactions this adds up.
  final int count;

  /// The family member; `null` for the user.
  final String? memberId;
  final String? memberName;

  @override
  List<Object?> get props => [
    date,
    type,
    categoryId,
    categoryName,
    categoryIcon,
    sourceName,
    isScheduled,
    amountMinor,
    count,
    memberId,
    memberName,
  ];
}

class MonthlySummary extends Equatable {
  const MonthlySummary({
    required this.month,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  /// The first day of the month.
  final CalendarDate month;
  final int incomeMinor;
  final int expenseMinor;

  int get savedMinor => incomeMinor - expenseMinor;

  /// Part of the income that was not spent. Negative when more was spent;
  /// `null` without income.
  double? get savingsPercent =>
      incomeMinor == 0 ? null : savedMinor * 100 / incomeMinor;

  bool get isEmpty => incomeMinor == 0 && expenseMinor == 0;

  @override
  List<Object?> get props => [month, incomeMinor, expenseMinor];
}

/// One part of a total, such as a category or an income source.
class AmountShare extends Equatable {
  const AmountShare({
    required this.name,
    required this.iconKey,
    required this.amountMinor,
    required this.count,
  });

  final String name;
  final String iconKey;
  final int amountMinor;

  /// Number of transactions.
  final int count;

  @override
  List<Object?> get props => [name, iconKey, amountMinor, count];
}

/// Spending in one category in two periods.
class CategoryChange extends Equatable {
  const CategoryChange({
    required this.name,
    required this.iconKey,
    required this.currentMinor,
    required this.previousMinor,
  });

  final String name;
  final String iconKey;
  final int currentMinor;
  final int previousMinor;

  int get differenceMinor => currentMinor - previousMinor;

  @override
  List<Object?> get props => [name, iconKey, currentMinor, previousMinor];
}

/// A month next to the one before it.
class MonthComparison extends Equatable {
  const MonthComparison({
    required this.current,
    required this.previous,
    required this.categories,
    required this.lastDay,
    required this.previousLastDay,
  });

  final MonthlySummary current;
  final MonthlySummary previous;

  /// Categories that changed, the largest change first.
  final List<CategoryChange> categories;

  /// Both months are counted up to these days. A running month is compared
  /// with the same days of the previous one, so that it does not look cheap.
  final CalendarDate lastDay;
  final CalendarDate previousLastDay;

  @override
  List<Object?> get props => [
    current,
    previous,
    categories,
    lastDay,
    previousLastDay,
  ];
}

/// How money is spent over a period.
class SpendingPattern extends Equatable {
  const SpendingPattern({
    required this.from,
    required this.to,
    required this.scheduledMinor,
    required this.everydayMinor,
    required this.everydayCount,
    required this.weekdayAverages,
    required this.highestDay,
    required this.mostFrequent,
  });

  final CalendarDate from;
  final CalendarDate to;

  /// EMIs and recurring expenses.
  final int scheduledMinor;

  /// All other spending. The figures below are only about this part, because
  /// a rent payment says nothing about the day it falls on.
  final int everydayMinor;
  final int everydayCount;

  /// Average for a Monday to a Sunday. Days without spending count as zero.
  final List<int> weekdayAverages;
  final ({CalendarDate date, int amountMinor})? highestDay;

  /// Categories with the most purchases, most first.
  final List<AmountShare> mostFrequent;

  int get totalMinor => scheduledMinor + everydayMinor;
  int get days => daysBetween(from, to);
  int get dailyAverageMinor => (everydayMinor / days).round();
  int get averagePurchaseMinor =>
      everydayCount == 0 ? 0 : (everydayMinor / everydayCount).round();

  /// Number of days, with both ends included.
  static int daysBetween(CalendarDate from, CalendarDate to) =>
      // UTC, so that daylight saving does not change the result.
      DateTime.utc(
        to.year,
        to.month,
        to.day,
      ).difference(DateTime.utc(from.year, from.month, from.day)).inDays +
      1;

  @override
  List<Object?> get props => [
    from,
    to,
    scheduledMinor,
    everydayMinor,
    everydayCount,
    weekdayAverages,
    highestDay,
    mostFrequent,
  ];
}

/// Income and expenses of the last [monthCount] months in one currency, and
/// the figures that the insights pages show.
class InsightsReport extends Equatable {
  const InsightsReport({
    required this.today,
    required this.currencyCode,
    required this.currencies,
    required this.firstDay,
    required this.records,
  });

  /// This month and the five before it.
  static const monthCount = 6;

  /// How far back [spendingPattern] looks.
  static const patternDays = 90;

  final CalendarDate today;
  final String currencyCode;

  /// All currencies that have transactions.
  final List<String> currencies;

  /// Day of the very first transaction, also before the report.
  final CalendarDate? firstDay;
  final List<DailyRecord> records;

  bool get isEmpty => records.isEmpty;

  static CalendarDate firstMonth(CalendarDate today) =>
      CalendarDate(today.year, today.month - monthCount + 1, 1);

  static CalendarDate _lastDayOf(CalendarDate month) =>
      CalendarDate(month.year, month.month + 1, 0);

  Iterable<DailyRecord> _between(CalendarDate from, CalendarDate to) =>
      records.where((record) => record.date >= from && record.date <= to);

  MonthlySummary _summary(CalendarDate month, CalendarDate to) {
    var income = 0;
    var expense = 0;
    for (final record in _between(month, to)) {
      if (record.type == TransactionType.income) {
        income += record.amountMinor;
      } else {
        expense += record.amountMinor;
      }
    }
    return MonthlySummary(
      month: month,
      incomeMinor: income,
      expenseMinor: expense,
    );
  }

  /// Oldest first; the last one is the current month.
  List<MonthlySummary> get months {
    final first = firstMonth(today);
    return [
      for (var i = 0; i < monthCount; i++)
        if (CalendarDate(first.year, first.month + i, 1) case final month)
          _summary(month, _lastDayOf(month)),
    ];
  }

  /// Up to three finished months, newest first, that are good for averages.
  /// Leaves out months in which the user had not started yet or started late.
  List<MonthlySummary> get recentFullMonths {
    final start = firstDay;
    if (start == null) return const [];
    return [
      for (final month in months.reversed.skip(1))
        if (start <= month.month.addDays(4) && !month.isEmpty) month,
    ].take(3).toList();
  }

  /// Spending per category in a month, largest first.
  List<AmountShare> categoriesIn(CalendarDate month) => _shares(
    _between(
      month,
      _lastDayOf(month),
    ).where((record) => record.type == TransactionType.expense),
    _byCategory,
  );

  /// Income per source in a month, largest first. Income without a source is
  /// listed under its category.
  List<AmountShare> incomeIn(CalendarDate month) => _shares(
    _between(
      month,
      _lastDayOf(month),
    ).where((record) => record.type == TransactionType.income),
    (record) {
      final name = record.sourceName ?? record.categoryName;
      return (name, name);
    },
  );

  static List<AmountShare> _shares(
    Iterable<DailyRecord> records,
    (String key, String name) Function(DailyRecord record) groupOf,
  ) =>
      _group(records, groupOf).values.toList()
        ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

  static Map<String, AmountShare> _group(
    Iterable<DailyRecord> records,
    (String key, String name) Function(DailyRecord record) groupOf,
  ) {
    final shares = <String, AmountShare>{};
    for (final record in records) {
      final (key, name) = groupOf(record);
      final existing = shares[key];
      shares[key] = AmountShare(
        name: name,
        iconKey: existing?.iconKey ?? record.categoryIcon,
        amountMinor: (existing?.amountMinor ?? 0) + record.amountMinor,
        count: (existing?.count ?? 0) + record.count,
      );
    }
    return shares;
  }

  static (String, String) _byCategory(DailyRecord record) =>
      (record.categoryId, record.categoryName);

  /// Compares [month] with the one before it, or `null` when that one is
  /// outside the report or before the first transaction.
  MonthComparison? compare(CalendarDate month) {
    final previousMonth = CalendarDate(month.year, month.month - 1, 1);
    final previousEnd = _lastDayOf(previousMonth);
    final start = firstDay;
    if (previousMonth < firstMonth(today) ||
        start == null ||
        start > previousEnd) {
      return null;
    }

    final monthEnd = _lastDayOf(month);
    final isRunning = today < monthEnd && today >= month;
    final lastDay = isRunning ? today : monthEnd;
    final previousLastDay = isRunning
        ? CalendarDate.clamped(
            previousMonth.year,
            previousMonth.month,
            today.day,
          )
        : previousEnd;

    Map<String, AmountShare> spending(CalendarDate from, CalendarDate to) =>
        _group(
          _between(
            from,
            to,
          ).where((record) => record.type == TransactionType.expense),
          _byCategory,
        );

    final current = spending(month, lastDay);
    final previous = spending(previousMonth, previousLastDay);
    final changes =
        [
          for (final id in {...current.keys, ...previous.keys})
            if (current[id] ?? previous[id] case final category?)
              CategoryChange(
                name: category.name,
                iconKey: category.iconKey,
                currentMinor: current[id]?.amountMinor ?? 0,
                previousMinor: previous[id]?.amountMinor ?? 0,
              ),
        ].where((change) => change.differenceMinor != 0).toList()..sort(
          (a, b) => b.differenceMinor.abs().compareTo(a.differenceMinor.abs()),
        );

    return MonthComparison(
      current: _summary(month, lastDay),
      previous: _summary(previousMonth, previousLastDay),
      categories: changes,
      lastDay: lastDay,
      previousLastDay: previousLastDay,
    );
  }

  /// Spending of the last [patternDays] days, or since the first transaction.
  /// `null` without expenses.
  SpendingPattern? get spendingPattern {
    final start = firstDay;
    if (start == null) return null;
    final earliest = today.addDays(1 - patternDays);
    final from = start > earliest ? start : earliest;
    if (from > today) return null;

    final expenses = [
      for (final record in _between(from, today))
        if (record.type == TransactionType.expense) record,
    ];
    if (expenses.isEmpty) return null;
    final everyday = [
      for (final record in expenses)
        if (!record.isScheduled) record,
    ];

    final weekdayTotals = List.filled(7, 0);
    final weekdayCounts = List.filled(7, 0);
    final byDay = <CalendarDate, int>{};
    for (final record in everyday) {
      weekdayTotals[record.date.weekday - 1] += record.amountMinor;
      byDay[record.date] = (byDay[record.date] ?? 0) + record.amountMinor;
    }
    for (var day = from; day <= today; day = day.addDays(1)) {
      weekdayCounts[day.weekday - 1]++;
    }
    final highest = byDay.entries.fold<MapEntry<CalendarDate, int>?>(
      null,
      (best, day) => best == null || day.value > best.value ? day : best,
    );

    return SpendingPattern(
      from: from,
      to: today,
      scheduledMinor: _total(expenses.where((record) => record.isScheduled)),
      everydayMinor: _total(everyday),
      everydayCount: everyday.fold(0, (sum, record) => sum + record.count),
      weekdayAverages: [
        for (var i = 0; i < 7; i++)
          (weekdayTotals[i] / math.max(weekdayCounts[i], 1)).round(),
      ],
      highestDay: highest == null
          ? null
          : (date: highest.key, amountMinor: highest.value),
      mostFrequent: (_shares(
        everyday,
        _byCategory,
      )..sort((a, b) => b.count.compareTo(a.count))).take(3).toList(),
    );
  }

  /// Everyday spending per category: EMIs and recurring expenses left out.
  Map<String, AmountShare> everydaySpending(CalendarDate month) => _group(
    _between(month, _lastDayOf(month)).where(
      (record) => record.type == TransactionType.expense && !record.isScheduled,
    ),
    _byCategory,
  );

  static int _total(Iterable<DailyRecord> records) =>
      records.fold(0, (sum, record) => sum + record.amountMinor);

  @override
  List<Object?> get props => [
    today,
    currencyCode,
    currencies,
    firstDay,
    records,
  ];
}
