import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../core/database/test_database.dart' show ResultExpectations;
import 'app_launcher.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  final today = CalendarDate.today();

  /// The first day of a month, counted back from this one.
  CalendarDate month(int ago) => CalendarDate(today.year, today.month - ago, 1);

  Future<void> addMonths({String? secondCurrency}) async {
    final accounts = getIt<AccountRepository>();
    Future<void> fill(String? currency, int factor) async {
      final account = await accounts
          .createAccount(
            AccountDraft(
              name: 'Bank $factor',
              type: AccountType.bank,
              currencyCode: currency ?? 'INR',
            ),
          )
          .value;
      Future<void> add(CalendarDate date, int amount, String? category) =>
          getIt<TransactionRepository>()
              .createTransaction(
                TransactionDraft(
                  type: category == null
                      ? TransactionType.income
                      : TransactionType.expense,
                  accountId: account.id,
                  categoryId: category ?? DefaultCategoryIds.salary,
                  amountMinor: amount * factor,
                  description: 'Entry',
                  date: date,
                ),
              )
              .value;
      for (final ago in [2, 1, 0]) {
        await add(month(ago), 5000000, null);
        await add(month(ago), 4500000, DefaultCategoryIds.rent);
      }
      await add(month(0), 100000, DefaultCategoryIds.food);
    }

    await fill(null, 1);
    if (secondCurrency != null) await fill(secondCurrency, 2);
  }

  Future<void> open(WidgetTester tester, String path) async {
    GoRouter.of(MessengerService.rootNavigatorKey.currentContext!)
        .push<void>(path)
        .ignore();
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the overview and savings show real percentages', (tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: addMonths);
    await tapText(tester, 'Insights');
    expect(find.text('₹4,000.00'), findsOneWidget);
    expect(find.text('8%'), findsOneWidget);
    await tapText(tester, 'Savings percentage');
    // ₹14,000 of ₹1,50,000 over all months.
    expect(find.text('9%'), findsOneWidget);
    expect(find.text('10%'), findsNWidgets(2));
  });

  testWidgets('comparison names the change and the months', (tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: addMonths);
    await open(tester, '/insights/monthly');
    expect(find.text('2% more than ₹45,000.00'), findsOneWidget);
    await scrollTo(tester, find.text('+₹1,000.00'));
    await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('Same as before'), findsNWidgets(3));
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing to compare yet'), findsOneWidget);
  });

  testWidgets('suggestions open the page that helps', (tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: addMonths);
    await open(tester, '/insights/tips');
    expect(find.text('What you can improve'), findsOneWidget);
    expect(find.textContaining('You keep 10%'), findsOneWidget);
    expect(find.textContaining('₹5,000.00 less each month'), findsOneWidget);
    await tapText(tester, 'Save more each month');
    expect(find.text('By month'), findsOneWidget);
  });

  testWidgets('several currencies can be chosen', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () => addMonths(secondCurrency: 'USD'),
    );
    await open(tester, '/insights/categories');
    expect(find.text('₹46,000.00'), findsOneWidget);
    await tapText(tester, 'USD');
    expect(find.text(r'$92,000.00'), findsOneWidget);
  });

  testWidgets('pages fit a small phone with larger text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, savedProfile: savedProfile, prepare: addMonths);
    for (final page in [
      'monthly',
      'spending',
      'savings',
      'tips',
      'categories',
      'income',
    ]) {
      await open(tester, '/insights/$page');
      expect(find.text('Something went wrong'), findsNothing, reason: page);
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
  });
}
