import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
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

  Future<String> addAccount(
    String name, {
    int balance = 0,
    String currencyCode = 'INR',
  }) async {
    final account = await getIt<AccountRepository>()
        .createAccount(
          AccountDraft(
            name: name,
            type: AccountType.bank,
            openingBalanceMinor: balance,
            currencyCode: currencyCode,
          ),
        )
        .value;
    return account.id;
  }

  Future<void> addTransfer(String from, String to, int amount, String title) =>
      getIt<TransactionRepository>()
          .createTransfer(
            TransferDraft(
              fromAccountId: from,
              toAccountId: to,
              amountMinor: amount,
              date: CalendarDate.today(),
              description: title,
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
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Future<void> waitForMessage(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  Future<int> balance(String id) =>
      getIt<AccountRepository>().getBalance(id).value;

  testWidgets('the form shows balances before saving', (tester) async {
    late String bank;
    late String wallet;
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        bank = await addAccount('Bank', balance: 100000);
        wallet = await addAccount('Wallet', balance: 5000);
        await addAccount('Dollars', currencyCode: 'USD');
      },
    );
    await tapText(tester, 'Transfer');
    await choose(tester, 'From account', 'Bank');
    expect(find.text('Balance ₹1,000.00'), findsOneWidget);
    expect(find.text('After this transfer'), findsNothing);

    await tester.enterText(field('Amount'), '300');
    await choose(tester, 'To account', 'Dollars');
    await tapText(tester, 'Add transfer');
    expect(find.text('Choose an account in INR'), findsOneWidget);
    expect(find.text('After this transfer'), findsNothing);

    await choose(tester, 'To account', 'Wallet');
    expect(find.text('₹700.00'), findsOneWidget);
    expect(find.text('₹350.00'), findsOneWidget);

    // The other way round there is not enough money.
    await tapText(tester, 'Swap accounts');
    expect(find.text('₹1,300.00'), findsOneWidget);
    expect(find.textContaining('Wallet would go below zero'), findsOneWidget);

    await tapText(tester, 'Add transfer');
    expect(await balance(bank), 130000);
    expect(await balance(wallet), -25000);
  });

  testWidgets('history by account, then undo a transfer', (tester) async {
    late String bank;
    late String wallet;
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        bank = await addAccount('Bank', balance: 100000);
        wallet = await addAccount('Wallet');
        final savings = await addAccount('Savings');
        await addTransfer(bank, wallet, 30000, 'Cash out');
        await addTransfer(bank, savings, 20000, 'Put aside');
      },
    );
    await tapText(tester, 'Transfer');
    await tester.tap(find.byTooltip('Transfer history'));
    await tester.pumpAndSettle();
    expect(find.text('Moved this month'), findsOneWidget);
    expect(find.text('₹500.00'), findsOneWidget);
    expect(find.text('Bank → Wallet'), findsOneWidget);
    expect(find.text('Bank → Savings'), findsOneWidget);

    await tapText(tester, 'Wallet');
    expect(find.text('Put aside'), findsNothing);
    expect(find.text('+₹300.00'), findsOneWidget);

    await tapText(tester, 'Cash out');
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Balances now'), findsOneWidget);
    expect(find.text('₹500.00'), findsOneWidget);
    await tapText(tester, 'Delete transfer');
    expect(
      find.text('The money goes back from Wallet to Bank.'),
      findsOneWidget,
    );
    await tapText(tester, 'Delete');

    expect(
      find.text('Nothing moved into or out of this account.'),
      findsOneWidget,
    );
    expect(await balance(bank), 80000);
    expect(await balance(wallet), 0);
    await waitForMessage(tester);
    await tapText(tester, 'All');
    expect(find.text('Put aside'), findsOneWidget);
  });

  testWidgets('one account is not enough', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () => addAccount('Bank'),
    );
    await tapText(tester, 'Transfer');
    expect(find.text('Add a second account to transfer to.'), findsOneWidget);
  });
}
