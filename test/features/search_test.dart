import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/income/domain/repositories/income_source_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/search/domain/search_everything.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../core/database/test_database.dart' show ResultExpectations;
import 'app_launcher.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  Finder title(String text) =>
      find.descendant(of: find.byType(AppBar), matching: find.text(text));

  Future<void> addRecords() async {
    final account = await getIt<AccountRepository>()
        .createAccount(
          const AccountDraft(
            name: 'Travel card',
            type: AccountType.creditCard,
            institutionName: 'Axis Bank',
            lastFourDigits: '4321',
          ),
        )
        .value;
    final schedules = getIt<RecurringScheduleRepository>();
    for (final (name, category, lender) in [
      ('Bike loan', ScheduleCategory.emi, 'Bajaj'),
      ('Flat', ScheduleCategory.rent, null),
    ]) {
      await schedules
          .createSchedule(
            RecurringScheduleDraft(
              name: name,
              type: ScheduleType.expense,
              category: category,
              amountMinor: 100000,
              accountId: account.id,
              frequency: ScheduleFrequency.monthly,
              startDate: CalendarDate.today(),
              lenderName: lender,
              totalInstallments: category == ScheduleCategory.emi ? 12 : null,
            ),
          )
          .value;
    }
    final wallet = await getIt<AccountRepository>()
        .createAccount(
          const AccountDraft(name: 'Wallet', type: AccountType.cash),
        )
        .value;
    await getIt<IncomeSourceRepository>()
        .createSource(
          IncomeSourceDraft(
            name: 'Acme',
            type: IncomeSourceType.salary,
            defaultAmountMinor: 5000000,
            accountId: wallet.id,
          ),
          schedule: IncomeScheduleDraft(
            frequency: ScheduleFrequency.monthly,
            startDate: CalendarDate.today(),
          ),
        )
        .value;
    for (var i = 1; i <= 7; i++) {
      await getIt<TransactionRepository>()
          .createTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              accountId: account.id,
              categoryId: DefaultCategoryIds.food,
              amountMinor: 1000 * i,
              description: 'Snack $i',
              date: CalendarDate.today().addDays(-i),
            ),
          )
          .value;
    }
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(EditableText), text);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String scope) async {
    final chip = find.widgetWithText(ChoiceChip, scope);
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  Future<void> openSearch(WidgetTester tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: addRecords);
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Find anything'), findsOneWidget);
  }

  testWidgets('finds every kind of record by its details', (tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: addRecords);

    Future<Map<String, List<String>>> found(String query) async {
      final results = await getIt<SearchEverything>()(query).value;
      return {
        'accounts': [for (final item in results.accounts) item.account.name],
        'categories': [for (final item in results.categories) item.name],
        'schedules': [for (final item in results.schedules) item.schedule.name],
        'transactions': [
          for (final item in results.transactions) item.transaction.description,
        ],
      }..removeWhere((_, names) => names.isEmpty);
    }

    for (final query in ['AXIS', '4321', 'credit card']) {
      expect(await found(query), {
        'accounts': ['Travel card'],
      });
    }
    expect(await found('bajaj'), {
      'schedules': ['Bike loan'],
    });
    expect(await found(' rent '), {
      'categories': ['Rent'],
      'schedules': ['Flat'],
    });
    expect(await found('snack 3'), {
      'transactions': ['Snack 3'],
    });
    // The account name finds what belongs to the account as well.
    final travel = await found('travel');
    expect(travel['accounts'], ['Travel card']);
    expect(travel['categories'], ['Travel']);
    expect(travel['schedules'], ['Bike loan', 'Flat']);
    expect(travel['transactions'], hasLength(7));
    expect(await found('100%'), isEmpty);
    expect(await found('  '), isEmpty);
  });

  testWidgets('results open their own page', (tester) async {
    await openSearch(tester);
    for (final (query, name, page) in [
      ('axis', 'Travel card', 'Account details'),
      ('groc', 'Groceries', 'Edit category'),
      ('bajaj', 'Bike loan', 'EMI details'),
      ('flat', 'Flat', 'Recurring expense'),
      ('acme', 'Acme', 'Income source'),
      ('snack 3', 'Snack 3', 'Transaction details'),
    ]) {
      await search(tester, query);
      await tester.tap(find.widgetWithText(ListTile, name));
      await tester.pumpAndSettle();
      expect(title(page), findsOneWidget, reason: name);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(title('Search'), findsOneWidget);
    }
  });

  testWidgets('chips narrow the results and "See all" shows the rest', (
    tester,
  ) async {
    await openSearch(tester);
    await search(tester, 'snack');
    expect(find.text('Snack 7'), findsNothing);
    await tapText(tester, 'See all');
    await tester.scrollUntilVisible(
      find.text('Snack 7'),
      200,
      scrollable: find.byType(Scrollable).last,
    );

    await choose(tester, 'Accounts');
    expect(find.text('No results'), findsOneWidget);
    await search(tester, 'axis');
    expect(find.text('Travel card'), findsOneWidget);
    await choose(tester, 'Categories');
    expect(find.text('No results'), findsOneWidget);
    await choose(tester, 'All');
    expect(find.text('Travel card'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.clear_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Find anything'), findsOneWidget);
  });
}
