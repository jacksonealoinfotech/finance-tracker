import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../core/database/test_database.dart' show ResultExpectations;
import 'app_launcher.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  final today = CalendarDate.today();
  late String accountId;

  Future<void> addAccount() async {
    final account = await getIt<AccountRepository>()
        .createAccount(
          const AccountDraft(
            name: 'Bank',
            type: AccountType.bank,
            openingBalanceMinor: 1000000,
          ),
        )
        .value;
    accountId = account.id;
  }

  Future<void> add(
    int amount, {
    String categoryId = DefaultCategoryIds.food,
    TransactionType type = TransactionType.expense,
    CalendarDate? date,
  }) => getIt<TransactionRepository>()
      .createTransaction(
        TransactionDraft(
          type: type,
          accountId: accountId,
          categoryId: categoryId,
          amountMinor: amount,
          description: 'Entry $amount',
          date: date ?? today,
        ),
      )
      .value;

  Future<void> addBill(String name, CalendarDate date) =>
      getIt<RecurringScheduleRepository>()
          .createSchedule(
            RecurringScheduleDraft(
              name: name,
              type: ScheduleType.expense,
              category: ScheduleCategory.emi,
              amountMinor: 77700,
              accountId: accountId,
              frequency: ScheduleFrequency.monthly,
              startDate: date,
              totalInstallments: 1,
            ),
          )
          .value;

  Future<void> scrollTo(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('month figures leave out other months and pending payments', (
    tester,
  ) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await addAccount();
        await add(
          500000,
          type: TransactionType.income,
          categoryId: DefaultCategoryIds.salary,
        );
        await add(30000);
        await add(90000, categoryId: DefaultCategoryIds.rent);
        await add(
          11100,
          date: CalendarDate(today.year, today.month, 1).addDays(-1),
        );
        await addBill('Late loan', today.addDays(-3));
        await addBill('Bike loan', today.addDays(1));
        await addBill('Far loan', today.addDays(60));
      },
    );

    expect(find.text('₹13,689.00'), findsOneWidget);
    expect(find.text('₹5,000.00'), findsOneWidget);
    expect(find.text('₹1,200.00'), findsOneWidget);
    expect(find.text('₹3,800.00'), findsOneWidget);

    await scrollTo(tester, 'Food');
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);

    await scrollTo(tester, 'Bike loan');
    expect(find.text('Due tomorrow'), findsOneWidget);
    expect(find.textContaining('Overdue since'), findsOneWidget);
    expect(find.text('Far loan'), findsNothing);
  });

  testWidgets('small categories are grouped and returning reloads', (
    tester,
  ) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await addAccount();
        for (final (index, id) in [
          DefaultCategoryIds.food,
          DefaultCategoryIds.rent,
          DefaultCategoryIds.fuel,
          DefaultCategoryIds.travel,
          DefaultCategoryIds.medical,
          DefaultCategoryIds.shopping,
        ].indexed) {
          await add(60000 - index * 10000, categoryId: id);
        }
      },
    );
    await scrollTo(tester, '2 more categories');
    // Travel, and the other two together.
    expect(find.text('₹300.00'), findsNWidgets(2));
    await scrollTo(tester, 'Nothing is due');

    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pumpAndSettle();
    expect(find.text('Nothing is due'), findsOneWidget);
  });
}
