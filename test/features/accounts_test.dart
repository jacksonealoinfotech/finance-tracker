import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../core/database/test_database.dart' show ResultExpectations;
import 'app_launcher.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  Future<void> addAccount(
    String name,
    int balance, {
    AccountType type = AccountType.bank,
  }) => getIt<AccountRepository>()
      .createAccount(
        AccountDraft(name: name, type: type, openingBalanceMinor: balance),
      )
      .value;

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> back(WidgetTester tester) async {
    await tester.tap(find.byType(BackButton));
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

  /// Lets a message at the bottom go away, so that it covers nothing.
  Future<void> waitForMessage(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  testWidgets('cash first, then a bank account with details', (tester) async {
    await launch(tester, savedProfile: savedProfile);
    await tapText(tester, 'Accounts');
    await tapText(tester, 'Add cash');
    expect(find.text('Last 4 digits (optional)'), findsNothing);
    await tester.enterText(field('Opening balance'), '500');
    await tapText(tester, 'Save');
    expect(find.text('₹500.00'), findsNWidgets(2));

    await waitForMessage(tester);
    await tapText(tester, 'Account');
    await tester.enterText(field('Account name'), 'Salary');
    await choose(tester, 'Account type', 'Bank account');
    await tester.enterText(field('Bank name (optional)'), 'HDFC Bank');
    await tester.enterText(field('Last 4 digits (optional)'), '12');
    await tester.enterText(field('Opening balance'), '1000');
    await tapText(tester, 'Save');
    expect(find.text('Enter 4 digits'), findsOneWidget);
    await tester.enterText(field('Last 4 digits (optional)'), '1234');
    await tapText(tester, 'Save');

    expect(find.text('HDFC Bank •••• 1234'), findsOneWidget);
    expect(find.text('₹1,500.00'), findsOneWidget);
  });

  testWidgets('a credit card starts with the amount owed', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () => addAccount('Visa', -20000, type: AccountType.creditCard),
    );
    await tapText(tester, 'Accounts');
    expect(find.text('-₹200.00'), findsNWidgets(2));
    await tapText(tester, 'Visa');
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Opening amount owed'), '300');
    await tapText(tester, 'Save');
    expect(find.text('-₹300.00'), findsNWidgets(2));
  });

  testWidgets('transfer from the account page updates the calculation', (
    tester,
  ) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await addAccount('Bank', 100000);
        await addAccount('Wallet', 0);
      },
    );
    await tapText(tester, 'Accounts');
    await tapText(tester, 'Bank');
    await tapText(tester, 'Transfer money');
    await tester.enterText(field('Amount'), '250');
    // "From" is filled in, and the title is optional.
    await choose(tester, 'To account', 'Wallet');
    await tapText(tester, 'Add transfer');

    expect(find.text('₹750.00'), findsOneWidget);
    expect(find.text('-₹250.00'), findsWidgets);
    expect(find.text('Opening balance'), findsOneWidget);

    await waitForMessage(tester);
    await back(tester);
    await tapText(tester, 'Wallet');
    expect(find.text('₹250.00'), findsOneWidget);
    expect(find.text('+₹250.00'), findsWidgets);

    // It is in use now, so it can be hidden but not deleted.
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    expect(find.text('Delete account'), findsNothing);
    await tapText(tester, 'Hide account');
    await tapText(tester, 'Hide');
    expect(find.text('Wallet (hidden)'), findsOneWidget);
    await waitForMessage(tester);
    await back(tester);
    expect(find.text('Hidden accounts'), findsOneWidget);
    expect(find.text('₹750.00'), findsNWidgets(2));

    await tapText(tester, 'Wallet');
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Show account');
    await waitForMessage(tester);
    await back(tester);
    expect(find.text('Hidden accounts'), findsNothing);
    expect(find.text('₹1,000.00'), findsOneWidget);
  });

  testWidgets('an unused account can be deleted', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () => addAccount('Mistake', 0),
    );
    await tapText(tester, 'Accounts');
    await tapText(tester, 'Mistake');
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Delete account');
    await tapText(tester, 'Delete');
    expect(find.text('No accounts yet'), findsOneWidget);
  });
}
