import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/utils/app_date_format.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../core/database/test_database.dart' show ResultExpectations;
import 'app_launcher.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  Future<void> openPreferences(WidgetTester tester) async {
    await tapText(tester, 'Settings');
    await tapText(tester, 'App preferences');
  }

  Future<void> addExpense() async {
    final account = await getIt<AccountRepository>()
        .createAccount(
          const AccountDraft(
            name: 'Bank',
            type: AccountType.bank,
            openingBalanceMinor: 100000,
          ),
        )
        .value;
    await getIt<TransactionRepository>()
        .createTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            accountId: account.id,
            categoryId: DefaultCategoryIds.food,
            amountMinor: 20000,
            description: 'Lunch',
            date: CalendarDate(2026, 3, 9),
          ),
        )
        .value;
  }

  Future<String?> saved(String key) =>
      getIt<SettingsRepository>().getSetting(key).value;

  Brightness brightness(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(Scaffold).last)).brightness;

  testWidgets('the theme changes at once and is saved', (tester) async {
    await launch(tester, savedProfile: savedProfile);
    await openPreferences(tester);
    expect(brightness(tester), Brightness.light);
    await tapText(tester, 'Dark');
    expect(brightness(tester), Brightness.dark);
    expect(await saved(SettingKeys.theme), 'dark');
  });

  testWidgets('starts with the saved theme', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () => getIt<SettingsRepository>()
          .saveSetting(SettingKeys.theme, 'dark')
          .value,
    );
    expect(brightness(tester), Brightness.dark);
  });

  testWidgets('the date format changes on pages that are already open', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile, prepare: addExpense);
    await tapText(tester, 'Transactions');
    expect(find.text('Mar 9, 2026'), findsOneWidget);

    await openPreferences(tester);
    await tapText(tester, 'Date format');
    await tapText(
      tester,
      Formatters.formatDate(DateTime.now(), format: AppDateFormat.dayFirst),
    );
    expect(await saved(SettingKeys.dateFormat), 'dayFirst');

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText(tester, 'Transactions');
    expect(find.text('9 Mar 2026'), findsOneWidget);
  });

  testWidgets('the reminder time can be chosen', (tester) async {
    await launch(tester, savedProfile: savedProfile);
    await openPreferences(tester);
    await tapText(tester, 'Reminder time');
    expect(find.text('Remind me at'), findsOneWidget);
    await tester.tap(find.text('PM'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('9:00 PM'), findsOneWidget);
    expect(await saved(SettingKeys.reminderTime), '21:00');
  });

  Future<void> chooseDollars(WidgetTester tester) async {
    await openPreferences(tester);
    await tapText(tester, 'Currency');
    await tester.tap(find.text(r'US Dollar ($)'));
    await tester.pumpAndSettle();
  }

  testWidgets('without accounts the currency just changes', (tester) async {
    await launch(tester, savedProfile: savedProfile);
    await chooseDollars(tester);
    expect(find.text('Currency changed to US Dollar'), findsOneWidget);
    expect(find.text(r'US Dollar ($)'), findsOneWidget);
  });

  testWidgets('existing accounts change only when the user wants it', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile, prepare: addExpense);
    await chooseDollars(tester);
    expect(find.textContaining('You have 1 account in INR'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(find.text('Indian Rupee (₹)'), findsOneWidget);

    await tapText(tester, 'Currency');
    await tester.tap(find.text(r'US Dollar ($)'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Change all accounts');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText(tester, 'Home');
    expect(find.text(r'$800.00'), findsOneWidget);
    expect(find.textContaining('₹'), findsNothing);
  });
}
