import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'app_launcher.dart';

/// Every full-screen page and the title it must show.
const _pages = {
  '/transactions/new': 'Add transaction',
  '/categories': 'Categories',
  '/categories/new': 'Add category',
  '/categories/${DefaultCategoryIds.rent}/edit': 'Edit category',
  '/accounts': 'Accounts',
  '/accounts/new': 'Add account',
  '/transfer': 'Transfer money',
  '/transfers': 'Transfers',
  '/income': 'Income',
  '/income/sources': 'Income sources',
  '/income/sources/new': 'Add income source',
  '/income/salary': 'Salary schedule',
  '/income/history': 'Income history',
  '/emi': 'EMIs',
  '/emi/new': 'Add EMI',
  '/recurring': 'Recurring expenses',
  '/recurring/new': 'Add recurring expense',
  '/payments': 'Upcoming payments',
  '/calendar': 'Financial calendar',
  '/insights/income': 'Income analysis',
  '/insights/spending': 'Spending patterns',
  '/insights/savings': 'Savings percentage',
  '/insights/categories': 'Category analysis',
  '/insights/monthly': 'Monthly comparison',
  '/insights/tips': 'Suggestions',
  '/budgets': 'Budgets',
  '/budgets/new': 'Add budget',
  '/goals': 'Savings goals',
  '/goals/new': 'Add savings goal',
  '/debts': 'Borrowed money',
  '/debts/new': 'Add borrowed money',
  '/family': 'Family members',
  '/family/new': 'Add family member',
  '/family/me': 'Me',
  '/notifications': 'Notifications',
  '/search': 'Search',
  '/reports': 'Reports and export',
  '/backup': 'Backup and restore',
  '/preferences': 'App preferences',
  '/about': 'About',
  '/app-lock': 'App lock and privacy',
  '/app-lock/pin': 'Set a PIN',
};

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  Finder title(String text) =>
      find.descendant(of: find.byType(AppBar), matching: find.text(text));

  GoRouter router() =>
      GoRouter.of(MessengerService.rootNavigatorKey.currentContext!);

  for (final MapEntry(key: path, value: name) in _pages.entries) {
    testWidgets('$name opens and goes back ($path)', (tester) async {
      // Larger text, so that layouts are checked with some room to spare.
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await launch(tester, savedProfile: savedProfile);

      router().push<void>(path).ignore();
      await tester.pumpAndSettle();
      expect(title(name), findsOneWidget);
      expect(find.text('Something went wrong'), findsNothing);

      // Build the parts further down the page as well.
      final scrollable = find.byWidgetPredicate(
        (widget) => widget is ScrollView && widget is! GridView,
      );
      if (scrollable.evaluate().isNotEmpty) {
        await tester.drag(
          scrollable.last,
          const Offset(0, -2000),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(title('Hello, Ravi'), findsOneWidget);
    });
  }

  testWidgets('a page opened directly goes back to home', (tester) async {
    await launch(tester, savedProfile: savedProfile);
    router().go('/goals');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(title('Hello, Ravi'), findsOneWidget);
  });

  testWidgets('back returns to the tab that opened the page', (tester) async {
    await launch(tester, savedProfile: savedProfile);
    await tapText(tester, 'Schedules');
    await tapText(tester, 'EMIs');
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
    expect(title('Schedules'), findsOneWidget);
  });

  testWidgets('unknown item shows an error instead of crashing', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile);
    router().push<void>('/goals/missing').ignore();
    await tester.pumpAndSettle();
    expect(find.text('Something went wrong'), findsOneWidget);
    router().push<void>('/budgets/missing/edit').ignore();
    await tester.pumpAndSettle();
    expect(find.text('Something went wrong'), findsOneWidget);
    router().push<void>('/transactions/missing').ignore();
    await tester.pumpAndSettle();
    expect(find.text('Something went wrong'), findsOneWidget);
  });

  testWidgets('forms validate, then go back', (tester) async {
    await launch(tester, savedProfile: savedProfile);
    router().push<void>('/goals/new').ignore();
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(find.text('This field is required'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).first, 'Trip');
    await tester.enterText(find.byType(EditableText).at(1), '500');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(title('Hello, Ravi'), findsOneWidget);
    expect(find.text('Goal added'), findsOneWidget);
  });
}
