import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/insights/data/datasources/insights_local_data_source.dart';
import 'package:finanace_tracker/features/insights/data/repositories/insights_repository_impl.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:finanace_tracker/features/insights/domain/services/financial_advisor.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/database/test_database.dart';

void main() {
  late TestDatabase db;
  late InsightsRepositoryImpl insights;
  late String accountId;

  setUp(() async {
    db = TestDatabase();
    insights = InsightsRepositoryImpl(
      db.database,
      const InsightsLocalDataSource(),
    );
    accountId = await db.addAccount();
  });

  Future<String> add(
    String date,
    int amount, {
    String categoryId = DefaultCategoryIds.food,
    bool isIncome = false,
    String? account,
  }) async {
    final transaction = await db.transactions
        .createTransaction(
          TransactionDraft(
            type: isIncome ? TransactionType.income : TransactionType.expense,
            accountId: account ?? accountId,
            categoryId: isIncome ? DefaultCategoryIds.salary : categoryId,
            amountMinor: amount,
            description: 'Entry',
            date: CalendarDate.parse(date),
          ),
        )
        .value;
    return transaction.id;
  }

  Future<InsightsReport> report(String today, {String? currency}) => insights
      .getReport(
        today: CalendarDate.parse(today),
        preferredCurrency: 'INR',
        currencyCode: currency,
      )
      .value;

  const situation = (
    balanceMinor: 0,
    overdueCount: 0,
    monthlyLoansMinor: 0,
    subscriptionCount: 0,
    monthlySubscriptionsMinor: 0,
  );

  test('months leave out transfers, deleted and older records', () async {
    final other = await db.addAccount(name: 'Cash');
    await add('2025-12-31', 999);
    await add('2026-01-01', 10000, isIncome: true);
    await add('2026-06-30', 2500);
    await add('2026-06-30', 500, categoryId: DefaultCategoryIds.fuel);
    await add('2026-06-02', 10000, isIncome: true);
    final deleted = await add('2026-06-03', 777);
    await db.transactions.deleteTransaction(deleted).value;
    await db.transactions
        .createTransfer(
          TransferDraft(
            fromAccountId: accountId,
            toAccountId: other,
            amountMinor: 4000,
            date: CalendarDate(2026, 6, 4),
            description: 'Move',
          ),
        )
        .value;

    final result = await report('2026-06-30');
    expect(result.months, hasLength(6));
    expect(result.months.first.month, CalendarDate(2026, 1, 1));
    expect(result.months.first.savedMinor, 10000);
    expect(result.months.last.expenseMinor, 3000);
    expect(result.months.last.savingsPercent, 70);
    expect(result.months[1].savingsPercent, isNull);
    expect(result.categoriesIn(CalendarDate(2026, 6, 1)).map((c) => c.name), [
      'Food',
      'Fuel',
    ]);
    expect(result.incomeIn(CalendarDate(2026, 6, 1)).single.name, 'Salary');
  });

  test('a running month is compared with the same days', () async {
    await add('2026-02-10', 1000);
    await add('2026-02-25', 5000, categoryId: DefaultCategoryIds.travel);
    await add('2026-03-05', 1500);

    final running = (await report('2026-03-10'))
        .compare(CalendarDate(2026, 3, 1))!;
    expect(running.previousLastDay, CalendarDate(2026, 2, 10));
    expect(running.previous.expenseMinor, 1000);
    expect(running.categories.single.differenceMinor, 500);

    final finished = (await report('2026-04-02'))
        .compare(CalendarDate(2026, 3, 1))!;
    expect(finished.previousLastDay, CalendarDate(2026, 2, 28));
    expect(finished.previous.expenseMinor, 6000);
    expect(finished.categories.map((c) => '${c.name} ${c.differenceMinor}'), [
      'Travel -5000',
      'Food 500',
    ]);

    // Nothing was recorded before February.
    expect(
      (await report('2026-04-02')).compare(CalendarDate(2026, 2, 1)),
      isNull,
    );
    // Day 30 does not exist in February.
    expect(
      (await report('2026-03-30'))
          .compare(CalendarDate(2026, 3, 1))!
          .previousLastDay,
      CalendarDate(2026, 2, 28),
    );
  });

  test('patterns keep scheduled payments apart and count empty days', () async {
    db.today = CalendarDate(2026, 1, 14);
    await db.schedules
        .createSchedule(
          RecurringScheduleDraft(
            name: 'Rent',
            type: ScheduleType.expense,
            category: ScheduleCategory.rent,
            amountMinor: 90000,
            accountId: accountId,
            frequency: ScheduleFrequency.monthly,
            startDate: CalendarDate(2026, 1, 5),
          ),
        )
        .value;
    final rent = (await db.schedules.getOccurrences().value).first;
    await db.schedules
        .confirmOccurrence(rent.id, date: CalendarDate(2026, 1, 5))
        .value;
    // Thursday 1 January to Wednesday 14 January: two of each weekday.
    await add('2026-01-01', 1000);
    await add('2026-01-03', 2000, categoryId: DefaultCategoryIds.shopping);
    await add('2026-01-03', 1000);

    final pattern = (await report('2026-01-14')).spendingPattern!;
    expect(pattern.days, 14);
    expect(pattern.scheduledMinor, 90000);
    expect(pattern.everydayMinor, 4000);
    expect(pattern.averagePurchaseMinor, 1333);
    expect(pattern.weekdayAverages, [0, 0, 0, 500, 0, 1500, 0]);
    expect(pattern.highestDay, (
      date: CalendarDate(2026, 1, 3),
      amountMinor: 3000,
    ));
    expect(pattern.mostFrequent.first.name, 'Food');
    // Too old for the last 90 days.
    expect((await report('2026-05-14')).spendingPattern, isNull);
  });

  test('currencies are never added up', () async {
    final dollars = await db.addAccount(name: 'US', currencyCode: 'USD');
    await add('2026-01-02', 700, account: dollars);
    // Falls back to the currency that has data.
    expect((await report('2026-01-10')).currencyCode, 'USD');

    await add('2026-01-02', 100);
    final rupees = await report('2026-01-10');
    expect(rupees.currencies, ['INR', 'USD']);
    expect(rupees.months.last.expenseMinor, 100);
    expect(
      (await report('2026-01-10', currency: 'USD')).months.last.expenseMinor,
      700,
    );
  });

  group('suggestions', () {
    test('need a full month first', () async {
      expect(
        FinancialAdvisor.suggest(await report('2026-03-20'), situation),
        isEmpty,
      );
      // Started in the middle of February, so that month is incomplete.
      await add('2026-02-15', 1000, isIncome: true);
      await add('2026-03-02', 5000);
      expect(
        FinancialAdvisor.suggest(await report('2026-03-20'), situation),
        isEmpty,
      );
    });

    test('point out what to improve, most urgent first', () async {
      await add('2026-02-01', 100000, isIncome: true);
      await add('2026-02-10', 110000);
      await add('2026-03-02', 130000);

      expect(
        FinancialAdvisor.suggest(await report('2026-03-20'), (
          balanceMinor: 55000,
          overdueCount: 2,
          monthlyLoansMinor: 45000,
          subscriptionCount: 2,
          monthlySubscriptionsMinor: 500,
        )),
        [
          const OverduePayments(2),
          SpentMoreThanEarned(
            month: CalendarDate(2026, 2, 1),
            amountMinor: 10000,
          ),
          const HighLoanPayments(percent: 45, monthlyMinor: 45000),
          const LowSavings(percent: -10, monthlyCutMinor: 30000),
          const CategoryAboveUsual(
            name: 'Food',
            iconKey: 'food',
            currentMinor: 130000,
            usualMinor: 110000,
          ),
          const SmallReserve(months: 0.5, missingMinor: 275000),
          const SubscriptionCost(count: 2, yearlyMinor: 6000),
        ],
      );
    });

    test('say what goes well', () async {
      await add('2026-02-01', 100000, isIncome: true);
      await add('2026-02-10', 40000);
      await add('2026-03-02', 42000);
      expect(
        FinancialAdvisor.suggest(await report('2026-03-20'), (
          balanceMinor: 160000,
          overdueCount: 0,
          monthlyLoansMinor: 40000,
          subscriptionCount: 1,
          monthlySubscriptionsMinor: 500,
        )),
        const [GoodSavings(60), GoodReserve(4)],
      );
    });
  });
}
