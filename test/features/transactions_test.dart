import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../core/database/test_database.dart' show ResultExpectations;
import 'app_launcher.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  Future<String> addAccount(String name, {int balance = 0}) async {
    final account = await getIt<AccountRepository>()
        .createAccount(
          AccountDraft(
            name: name,
            type: AccountType.bank,
            openingBalanceMinor: balance,
          ),
        )
        .value;
    return account.id;
  }

  Future<FinanceTransaction> addExpense(
    String accountId, {
    String title = 'Lunch',
    CalendarDate? date,
  }) => getIt<TransactionRepository>()
      .createTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          accountId: accountId,
          categoryId: DefaultCategoryIds.food,
          amountMinor: 25000,
          description: title,
          date: date ?? CalendarDate.today(),
        ),
      )
      .value;

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> choose(WidgetTester tester, String label, String option) async {
    final dropdown = find.widgetWithText(
      DropdownButtonFormField<String>,
      label,
    );
    await tester.ensureVisible(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(option).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  testWidgets('first account, then an expense, shown everywhere', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile);
    await tapText(tester, 'Add');
    expect(find.text('Add an account first'), findsOneWidget);

    await tapText(tester, 'Add account');
    await tester.enterText(field('Account name'), 'HDFC');
    await choose(tester, 'Account type', 'Bank account');
    await tester.enterText(field('Opening balance'), '1000.50');
    await tapText(tester, 'Save');

    // Back on the form, which now has the account.
    expect(find.text('HDFC'), findsOneWidget);
    // Wait until the "Account added" message no longer covers the button.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapText(tester, 'Add expense');
    expect(find.text('Enter an amount'), findsOneWidget);
    expect(find.text('Please choose one'), findsOneWidget);

    await tester.enterText(field('Amount'), '250.25');
    await tester.enterText(field('Title'), 'Vegetables');
    await choose(tester, 'Category', 'Groceries');
    await tapText(tester, 'Add expense');

    expect(find.text('Hello, Ravi'), findsOneWidget);
    expect(find.text('₹750.25'), findsOneWidget);
    // The transaction and this month's savings.
    expect(find.text('-₹250.25'), findsNWidgets(2));

    await tapText(tester, 'Transactions');
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Groceries • HDFC'), findsOneWidget);
  });

  testWidgets('add income', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () => addAccount('HDFC'),
    );
    await tapText(tester, 'Add');
    await tapText(tester, 'Income');
    await tester.enterText(field('Amount'), '5000');
    await tester.enterText(field('Title'), 'Website');
    await choose(tester, 'Category', 'Freelance');
    await tapText(tester, 'Add income');

    expect(find.text('+₹5,000.00'), findsOneWidget);
    final saved = await getIt<TransactionRepository>().getTransactions().value;
    expect(saved.single.transaction.amountMinor, 500000);
    expect(saved.single.categoryName, 'Freelance');
  });

  testWidgets('transfer between two accounts, then edit it', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await addAccount('HDFC', balance: 100000);
        await addAccount('Wallet');
      },
    );
    await tapText(tester, 'Transfer');
    await tester.enterText(field('Amount'), '300');
    await tester.enterText(field('Title (optional)'), 'Cash out');
    await choose(tester, 'From account', 'HDFC');
    await choose(tester, 'To account', 'HDFC');
    await tapText(tester, 'Add transfer');
    expect(find.text('Choose a different account'), findsOneWidget);
    await choose(tester, 'To account', 'Wallet');
    await tapText(tester, 'Add transfer');

    // Moving money changes neither the total nor the month's figures.
    await tester.drag(find.byType(ListView).last, const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.text('₹1,000.00'), findsOneWidget);
    expect(find.text('₹0.00'), findsNWidgets(3));

    await tapText(tester, 'Cash out');
    // In the details and with its balance.
    expect(find.text('Wallet'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Amount'), '400');
    // Wait until the "Transfer added" message no longer covers the button.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapText(tester, 'Save changes');
    // The amount, and the new balance of the wallet.
    expect(find.text('₹400.00'), findsNWidgets(2));

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText(tester, 'Accounts');
    expect(find.text('₹600.00'), findsOneWidget);
    expect(find.text('₹400.00'), findsOneWidget);
  });

  testWidgets('details, edit and delete', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async => addExpense(await addAccount('HDFC')),
    );
    await tapText(tester, 'Lunch');
    expect(find.text('Transaction details'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('250.00'), findsOneWidget);
    // Changing the type needs a new category.
    await tapText(tester, 'Income');
    await tapText(tester, 'Save changes');
    expect(find.text('Please choose one'), findsOneWidget);
    await choose(tester, 'Category', 'Other Income');
    await tester.enterText(field('Title'), 'Refund');
    await tapText(tester, 'Save changes');
    expect(find.text('Refund'), findsOneWidget);
    expect(find.text('Other Income'), findsOneWidget);

    await tapText(tester, 'Delete transaction');
    await tapText(tester, 'Cancel');
    expect(find.text('Refund'), findsOneWidget);
    await tapText(tester, 'Delete transaction');
    await tapText(tester, 'Delete');
    expect(find.text('Hello, Ravi'), findsOneWidget);
    expect(find.text('No transactions yet'), findsOneWidget);
  });

  testWidgets('history filters by type and loads more', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        final id = await addAccount('HDFC');
        for (var day = 0; day < 60; day++) {
          await addExpense(
            id,
            title: 'Item $day',
            date: CalendarDate.today().addDays(-day),
          );
        }
      },
    );
    await tapText(tester, 'Transactions');
    expect(find.text('Yesterday'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Item 59'),
      500,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
      maxScrolls: 100,
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Income'));
    await tester.pumpAndSettle();
    expect(find.text('You have no income transactions.'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Expense'));
    await tester.pumpAndSettle();
    expect(find.text('Item 0'), findsOneWidget);
  });

  testWidgets('search finds titles and accounts', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async => addExpense(await addAccount('HDFC')),
    );
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();

    for (final (query, found) in [('hdf', true), ('zzz', false)]) {
      await tester.enterText(find.byType(EditableText), query);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Lunch'), found ? findsOneWidget : findsNothing);
    }
    expect(find.text('No results'), findsOneWidget);
  });

  testWidgets('renaming an account updates the list', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () => addAccount('HDFC', balance: 5000),
    );
    await tapText(tester, 'Accounts');
    await tapText(tester, 'HDFC');
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Account name'), 'Salary account');
    await tapText(tester, 'Save');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Salary account'), findsOneWidget);
    expect(find.text('₹50.00'), findsNWidgets(2));
  });
}
