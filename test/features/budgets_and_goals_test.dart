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

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> open(WidgetTester tester, String path) async {
    GoRouter.of(MessengerService.rootNavigatorKey.currentContext!)
        .push<void>(path)
        .ignore();
    await tester.pumpAndSettle();
  }

  Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
    await tester.ensureVisible(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  /// Lets a message at the bottom go away, so that it covers nothing.
  Future<void> waitForMessage(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  Future<void> openChoices(WidgetTester tester) async {
    await tester.tap(
      find.widgetWithText(DropdownButtonFormField<String>, 'Budget for'),
    );
    await tester.pumpAndSettle();
  }

  Future<void> addBudget(
    WidgetTester tester,
    String target,
    String amount,
  ) async {
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await openChoices(tester);
    await tester.tap(find.text(target).last);
    await tester.pumpAndSettle();
    await tester.enterText(field('Monthly limit'), amount);
    await tapText(tester, 'Save');
    await waitForMessage(tester);
  }

  testWidgets('budgets are saved and follow the spending', (tester) async {
    late String accountId;
    Future<void> spend(int amountMinor) => getIt<TransactionRepository>()
        .createTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            accountId: accountId,
            categoryId: DefaultCategoryIds.food,
            amountMinor: amountMinor,
            description: 'Lunch',
            date: CalendarDate.today(),
          ),
        )
        .value;

    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        final account = await getIt<AccountRepository>()
            .createAccount(
              const AccountDraft(name: 'Bank', type: AccountType.bank),
            )
            .value;
        accountId = account.id;
        await spend(40000);
      },
    );
    await open(tester, '/budgets');
    expect(find.text('No budgets yet'), findsOneWidget);

    await addBudget(tester, 'All spending', '2000');
    await addBudget(tester, 'Food', '500');
    expect(find.text('₹400.00 of ₹2,000.00\n₹1,600.00 left'), findsOneWidget);
    expect(
      find.text('₹400.00 of ₹500.00\nClose to the limit, ₹100.00 left'),
      findsOneWidget,
    );

    // The open page follows new transactions.
    await spend(20000);
    await tester.pumpAndSettle();
    expect(
      find.text('₹600.00 of ₹500.00\n₹100.00 over the limit'),
      findsOneWidget,
    );

    // What already has a budget cannot be chosen again.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await openChoices(tester);
    expect(find.text('Groceries'), findsWidgets);
    expect(find.text('Food'), findsNothing);
    expect(find.text('All spending'), findsNothing);
    await tester.tap(find.text('Groceries').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tapText(tester, 'Food');
    await tester.enterText(field('Monthly limit'), '1000');
    await tapText(tester, 'Save');
    expect(find.text('₹600.00 of ₹1,000.00\n₹400.00 left'), findsOneWidget);
    await waitForMessage(tester);

    await tapText(tester, 'Food');
    await tapTooltip(tester, 'Delete');
    await tapText(tester, 'Delete');
    expect(find.text('Food'), findsNothing);
    expect(find.text('All spending'), findsOneWidget);
  });

  testWidgets('a goal from the first saving to completed', (tester) async {
    await launch(tester, savedProfile: savedProfile);
    await open(tester, '/goals');
    expect(find.text('No savings goals yet'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(field('Goal name'), 'Goa trip');
    await tester.enterText(field('Target amount'), '1000');
    await tester.enterText(field('Already saved'), '400');
    await tapText(tester, 'Set a target date');
    await tapText(tester, 'Save');
    await waitForMessage(tester);
    expect(find.textContaining('₹400.00 of ₹1,000.00\nBy '), findsOneWidget);

    // Six months are left for the other 600.
    await tapText(tester, 'Goa trip');
    expect(find.text('₹600.00 to go'), findsOneWidget);
    expect(find.text('₹100.00'), findsOneWidget);

    await tapText(tester, 'Add money');
    await tester.enterText(field('Amount'), '600');
    await tapText(tester, 'Save');
    await waitForMessage(tester);
    expect(find.text('Target reached'), findsOneWidget);

    await tapText(tester, 'Mark as completed');
    await waitForMessage(tester);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Add money'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsOneWidget);
  });

  testWidgets('edit, remove money from, cancel and delete a goal', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile);
    await open(tester, '/goals');
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(field('Goal name'), 'Laptop');
    await tester.enterText(field('Target amount'), '1000');
    await tester.enterText(field('Already saved'), '250');
    await tapText(tester, 'Save');
    await waitForMessage(tester);

    await tapText(tester, 'Laptop');
    await tapTooltip(tester, 'Edit');
    expect(field('Already saved'), findsNothing);
    await tester.enterText(field('Target amount'), '2000');
    await tapText(tester, 'Save');
    await waitForMessage(tester);
    expect(find.text('₹1,750.00 to go'), findsOneWidget);

    // Deleting is possible only without money.
    await tapTooltip(tester, 'More');
    expect(find.text('Delete goal'), findsNothing);
    await tapText(tester, 'Cancel goal');
    await tapText(tester, 'Cancel goal');
    await waitForMessage(tester);
    expect(find.text('Cancelled'), findsOneWidget);
    await tapTooltip(tester, 'More');
    await tapText(tester, 'Reopen goal');
    await waitForMessage(tester);

    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tapTooltip(tester, 'Remove');
    await tapText(tester, 'Remove');
    await waitForMessage(tester);
    expect(find.text('₹2,000.00 to go'), findsOneWidget);

    await tapTooltip(tester, 'More');
    await tapText(tester, 'Delete goal');
    await tapText(tester, 'Delete');
    expect(find.text('No savings goals yet'), findsOneWidget);
  });
}
