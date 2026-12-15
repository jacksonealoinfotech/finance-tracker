import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/income/domain/repositories/income_source_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../core/database/test_database.dart' show ResultExpectations;
import 'app_launcher.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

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

  Future<void> open(WidgetTester tester, String path) async {
    GoRouter.of(MessengerService.rootNavigatorKey.currentContext!)
        .push<void>(path)
        .ignore();
    await tester.pumpAndSettle();
  }

  Future<void> waitForMessage(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  }

  Future<String> addAccount() async {
    final account = await getIt<AccountRepository>()
        .createAccount(const AccountDraft(name: 'HDFC', type: AccountType.bank))
        .value;
    return account.id;
  }

  /// Expected every week, starting today.
  Future<void> addExpectedIncome() async {
    final accountId = await addAccount();
    await getIt<IncomeSourceRepository>()
        .createSource(
          IncomeSourceDraft(
            name: 'Acme',
            type: IncomeSourceType.salary,
            defaultAmountMinor: 5000000,
            accountId: accountId,
          ),
          schedule: IncomeScheduleDraft(
            frequency: ScheduleFrequency.weekly,
            startDate: CalendarDate.today(),
          ),
        )
        .value;
  }

  testWidgets('set up a monthly salary', (tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: addAccount);
    await open(tester, '/income/salary');
    await tapText(tester, 'Set up salary');
    await tester.enterText(field('Employer'), 'Acme');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(find.text('Enter an amount'), findsOneWidget);
    await tester.enterText(field('Expected amount'), '50000');
    await choose(tester, 'Arrives from', 'Day 1');
    await choose(tester, 'Arrives by', 'Day 5');
    await tapText(tester, 'Save');

    expect(find.text('Salary schedule'), findsOneWidget);
    expect(find.text('Every month'), findsOneWidget);
    expect(find.text('₹50,000.00'), findsWidgets);
    expect(find.textContaining(' – '), findsWidgets);
  });

  testWidgets('confirm a salary from home', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: addExpectedIncome,
    );
    expect(find.text('₹0.00'), findsNWidgets(4));
    expect(find.text('Expected from today'), findsOneWidget);

    await tapText(tester, 'Acme');
    await tester.enterText(field('Amount received'), '51000');
    await tapText(tester, 'Confirm received');

    expect(find.text('Income to confirm'), findsNothing);
    expect(find.text('+₹51,000.00'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, 800));
    await tester.pumpAndSettle();
    // Balance, income and savings.
    expect(find.text('₹51,000.00'), findsNWidgets(3));

    await waitForMessage(tester);
    await open(tester, '/income');
    expect(find.text('₹51,000.00'), findsOneWidget);
    await tapText(tester, 'Income history');
    expect(find.text('+₹51,000.00'), findsOneWidget);
  });

  testWidgets('skipping records nothing and can be undone', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: addExpectedIncome,
    );
    await tapText(tester, 'Acme');
    await tapText(tester, 'It did not arrive, skip this one');
    expect(find.text('Income to confirm'), findsNothing);
    expect(find.text('No transactions yet'), findsOneWidget);

    await tapText(tester, 'Undo');
    expect(find.text('Income to confirm'), findsOneWidget);
    await waitForMessage(tester);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('one-time project income', (tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: addAccount);
    await open(tester, '/income/sources');
    await tapText(tester, 'Project');
    await tester.enterText(field('Project or client'), 'Bakery site');
    await tester.enterText(field('Expected amount (optional)'), '8000');
    await tapText(tester, 'Save');
    await waitForMessage(tester);

    await tapText(tester, 'Bakery site');
    expect(find.text('Nothing received yet'), findsOneWidget);
    await tapText(tester, 'Record income received');
    // Amount, title, category, source and account are filled in.
    expect(find.text('Project Income'), findsOneWidget);
    await tapText(tester, 'Add income');
    expect(find.text('+₹8,000.00'), findsOneWidget);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    expect(find.text('Delete source'), findsNothing);
    await tapText(tester, 'Hide source');
    await tapText(tester, 'Hide');
    expect(find.text('Bakery site (hidden)'), findsOneWidget);
  });

  testWidgets('an unused source can be deleted', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: addExpectedIncome,
    );
    await open(tester, '/income/sources');
    await tapText(tester, 'Acme');
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Delete source');
    await tapText(tester, 'Delete');
    expect(find.text('No income sources yet'), findsOneWidget);
  });
}
