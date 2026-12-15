import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../core/database/test_database.dart' show ResultExpectations;
import 'app_launcher.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> start(WidgetTester tester) => launch(
    tester,
    savedProfile: savedProfile,
    prepare: () async {
      await getIt<AccountRepository>()
          .createAccount(
            const AccountDraft(
              name: 'Bank',
              type: AccountType.bank,
              openingBalanceMinor: 100000,
            ),
          )
          .value;
    },
  );

  Future<void> open(WidgetTester tester, String path) async {
    GoRouter.of(MessengerService.rootNavigatorKey.currentContext!)
        .push<void>(path)
        .ignore();
    await tester.pumpAndSettle();
  }

  Future<void> waitForMessage(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String label, String option) async {
    final dropdown = find.widgetWithText(
      DropdownButtonFormField<String>,
      label,
    );
    await tester.ensureVisible(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  testWidgets('borrowed money from the first entry to paid back', (
    tester,
  ) async {
    await start(tester);
    await tapText(tester, 'Borrowed');
    expect(find.text('No borrowed money'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(field('Borrowed from'), 'Ravi');
    await tester.enterText(field('Amount to pay back'), '500');
    await tapText(tester, 'Set a due date');
    await tapText(tester, 'Add the money to an account');
    await tapText(tester, 'Save');
    await waitForMessage(tester);
    expect(
      find.textContaining('₹0.00 of ₹500.00 paid\n₹500.00 pending'),
      findsOneWidget,
    );

    await tapText(tester, 'Ravi');
    await tapText(tester, 'Add payment');
    await tester.enterText(field('Amount paid'), '600');
    await tapText(tester, 'Save');
    expect(find.text('This is more than what is left to pay.'), findsOneWidget);
    await waitForMessage(tester);
    await tester.enterText(field('Amount paid'), '200');
    await tapText(tester, 'Save');
    await waitForMessage(tester);
    expect(find.text('₹300.00 pending'), findsOneWidget);

    await tapText(tester, 'Add payment');
    await tapText(tester, 'Pay everything');
    await tapText(tester, 'Save');
    await waitForMessage(tester);
    expect(find.text('Everything is paid back'), findsOneWidget);
    expect(find.text('Add payment'), findsNothing);

    // The home page has the transactions, and the balance is as before.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('₹1,000.00'), findsOneWidget);
    await tapText(tester, 'Borrowed from Ravi');
    expect(find.byTooltip('Edit'), findsNothing);
    await tapText(tester, 'Borrowed money');
    expect(find.text('Debt details'), findsOneWidget);
  });

  testWidgets('the home page shows debts that are still to pay', (
    tester,
  ) async {
    await start(tester);
    await open(tester, '/debts/new');
    await tester.enterText(field('Borrowed from'), 'Asha');
    await tester.enterText(field('Amount to pay back'), '70');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    await waitForMessage(tester);
    // Away from the button and the bar at the bottom.
    await tester.drag(find.byType(ListView).last, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('Still to pay back'), findsOneWidget);
    await tester.tap(find.text('Asha'));
    await tester.pumpAndSettle();
    expect(find.text('Debt details'), findsOneWidget);
  });

  testWidgets('expenses of a family member', (tester) async {
    await start(tester);
    await tapText(tester, 'Family');
    expect(find.text('No family members yet'), findsOneWidget);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    // The relation is suggested as the name.
    await choose(tester, 'Relation', 'Mom');
    await tapText(tester, 'Save');
    await waitForMessage(tester);
    expect(find.text('Mom'), findsOneWidget);

    await open(tester, '/transactions/new');
    await tester.enterText(field('Amount'), '250');
    await tester.enterText(field('Title'), 'Medicine');
    await choose(tester, 'Category', 'Medical');
    await choose(tester, 'Whose expense', 'Mom');
    await tapText(tester, 'Add expense');
    await waitForMessage(tester);
    expect(find.text('Income ₹0.00\nExpenses ₹250.00'), findsOneWidget);

    await tapText(tester, 'Mom');
    expect(find.text('Medicine'), findsOneWidget);
    await tapText(tester, 'Medicine');
    expect(find.text('Family member'), findsOneWidget);

    // Deleting is possible only without records.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    expect(find.text('Delete member'), findsNothing);
    await tester.tapAt(const Offset(10, 600));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // The list of transactions can show one person.
    await tester.tap(find.text('Transactions').last);
    await tester.pumpAndSettle();
    Finder chip(String name) => find.widgetWithText(ChoiceChip, name);
    await tester.tap(chip('Me'));
    await tester.pumpAndSettle();
    expect(find.text('Medicine'), findsNothing);
    await tester.tap(chip('Mom'));
    await tester.pumpAndSettle();
    expect(find.text('Medicine'), findsOneWidget);

    await open(tester, '/reports');
    await tapText(tester, 'Expenses by family member');
  });
}
