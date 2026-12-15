import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/error/failure.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/goals/domain/entities/savings_goal.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/database/test_database.dart';

void main() {
  late TestDatabase db;
  final january = CalendarDate(2026, 1, 10);

  setUp(() => db = TestDatabase());

  group('budgets', () {
    BudgetDraft draft(
      String? categoryId, {
      int amountMinor = 10000,
      BudgetPeriod period = BudgetPeriod.monthly,
      CalendarDate? start,
      CalendarDate? end,
    }) => BudgetDraft(
      name: 'Budget',
      amountMinor: amountMinor,
      period: period,
      startDate: start ?? CalendarDate(2026, 1, 1),
      endDate: end,
      categoryId: categoryId,
    );

    Future<String> spend(
      String accountId,
      int amountMinor, {
      String categoryId = DefaultCategoryIds.food,
      CalendarDate? date,
    }) async {
      final saved = await db.transactions
          .createTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              accountId: accountId,
              categoryId: categoryId,
              amountMinor: amountMinor,
              description: 'Expense',
              date: date ?? january,
            ),
          )
          .value;
      return saved.id;
    }

    Future<List<int>> spent([CalendarDate? month]) async => [
      for (final item
          in await db.budgets
              .getMonthlyProgress(month: month ?? january, currencyCode: 'INR')
              .value)
        item.spentMinor,
    ];

    test('count the expenses of one month, currency and category', () async {
      final bank = await db.addAccount();
      final dollars = await db.addAccount(name: 'US', currencyCode: 'USD');
      await db.budgets.createBudget(draft(DefaultCategoryIds.rent)).value;
      await db.budgets.createBudget(draft(DefaultCategoryIds.food)).value;
      await db.budgets.createBudget(draft(null)).value;
      expect(await spent(), [0, 0, 0]);

      await spend(bank, 100, date: CalendarDate(2026, 1, 1));
      await spend(bank, 200, date: CalendarDate(2026, 1, 31));
      await spend(bank, 1000, categoryId: DefaultCategoryIds.rent);
      await spend(bank, 5, date: CalendarDate(2025, 12, 31));
      await spend(bank, 7, date: CalendarDate(2026, 2, 1));
      await spend(dollars, 9);
      final deleted = await spend(bank, 11);
      await db.transactions.deleteTransaction(deleted).value;

      // All spending first, then Food and Rent.
      expect(await spent(), [1300, 300, 1000]);
      expect(await spent(CalendarDate(2026, 2, 15)), [7, 7, 0]);
      // The budgets did not exist yet.
      expect(await spent(CalendarDate(2025, 12, 15)), isEmpty);
    });

    test('a category includes its subcategories', () async {
      final bank = await db.addAccount();
      final child = await db.categories
          .createCategory(
            const CategoryDraft(
              name: 'Restaurants',
              type: CategoryType.expense,
              icon: 'food',
              color: '#E65100',
              parentId: DefaultCategoryIds.food,
            ),
          )
          .value;
      await db.budgets.createBudget(draft(DefaultCategoryIds.food)).value;
      await db.budgets.createBudget(draft(child.id)).value;
      await spend(bank, 100);
      await spend(bank, 50, categoryId: child.id);
      expect(await spent(), [150, 50]);
    });

    test('there is one active budget per category and period', () async {
      for (final category in [null, DefaultCategoryIds.food]) {
        final first = await db.budgets.createBudget(draft(category)).value;
        expect(
          await db.budgets.createBudget(draft(category)).failure,
          isA<ValidationFailure>(),
        );
        await db.budgets
            .createBudget(draft(category, period: BudgetPeriod.yearly))
            .value;
        // It does not clash with itself.
        await db.budgets
            .updateBudget(first.id, draft(category, amountMinor: 5))
            .value;

        await db.budgets.setBudgetActive(first.id, isActive: false).value;
        await db.budgets.createBudget(draft(category)).value;
        expect(
          await db.budgets.setBudgetActive(first.id, isActive: true).failure,
          isA<ValidationFailure>(),
        );
      }
    });

    test('warn from 80% and again above the limit', () async {
      final budget = await db.budgets.createBudget(draft(null)).value;
      (bool, bool) state(int spentMinor) {
        final item = BudgetProgress(budget: budget, spentMinor: spentMinor);
        return (item.isNearLimit, item.isOverLimit);
      }

      expect(state(7999), (false, false));
      expect(state(8000), (true, false));
      expect(state(10000), (true, false));
      expect(state(10001), (false, true));
    });
  });

  group('goals', () {
    Future<SavingsGoal> goal({CalendarDate? date, int saved = 0}) => db.goals
        .createGoal(
          SavingsGoalDraft(
            name: 'Trip',
            targetAmountMinor: 100000,
            targetDate: date,
          ),
          alreadySavedMinor: saved,
        )
        .value;

    test('money saved before becomes the first contribution', () async {
      final saved = await goal(saved: 25000);
      expect(saved.currentAmountMinor, 25000);
      expect(saved.progress, 0.25);
      expect(await db.goals.getContributions(saved.id).value, hasLength(1));

      final empty = await goal();
      expect(await db.goals.getContributions(empty.id).value, isEmpty);
    });

    test('the monthly amount reaches the target in time', () async {
      Future<int?> needed(CalendarDate? date, {int saved = 0}) async =>
          (await goal(date: date, saved: saved)).monthlyAmountNeeded(january);

      expect(await needed(null), isNull);
      expect(await needed(january.addDays(-1)), isNull);
      expect(await needed(january, saved: 100000), isNull);
      expect(await needed(january), 100000);
      expect(await needed(CalendarDate(2026, 4, 10)), 33334);
      expect(await needed(CalendarDate(2026, 4, 11)), 25000);
      expect(await needed(CalendarDate(2027, 1, 10), saved: 40000), 5000);
    });

    test('only an unfinished goal can be overdue', () async {
      final late = january.addDays(-1);
      expect((await goal(date: late)).isOverdue(january), isTrue);
      expect((await goal(date: january)).isOverdue(january), isFalse);
      expect((await goal()).isOverdue(january), isFalse);
      final reached = await goal(date: late, saved: 120000);
      expect(reached.isOverdue(january), isFalse);
      expect(reached.remainingMinor, 0);
    });
  });
}
