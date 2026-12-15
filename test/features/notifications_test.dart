import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/budgets/domain/repositories/budget_repository.dart';
import 'package:finanace_tracker/features/budgets/domain/services/budget_alert_service.dart';
import 'package:finanace_tracker/features/income/domain/repositories/income_source_repository.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../core/database/test_database.dart' show ResultExpectations;
import 'app_launcher.dart';
import 'fake_notifications.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Finder title(String text) =>
      find.descendant(of: find.byType(AppBar), matching: find.text(text));
  FakeNotifications phone() =>
      getIt<NotificationService>() as FakeNotifications;

  Future<void> open(WidgetTester tester, String path) async {
    GoRouter.of(MessengerService.rootNavigatorKey.currentContext!)
        .push<void>(path)
        .ignore();
    await tester.pumpAndSettle();
  }

  Future<String> addAccount() async {
    final account = await getIt<AccountRepository>()
        .createAccount(const AccountDraft(name: 'Bank', type: AccountType.bank))
        .value;
    return account.id;
  }

  testWidgets('an expense over the budget alerts the phone and the page', (
    tester,
  ) async {
    final today = CalendarDate.today();
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        final bank = await addAccount();
        await getIt<BudgetRepository>()
            .createBudget(
              BudgetDraft(
                name: 'Food',
                amountMinor: 50000,
                period: BudgetPeriod.monthly,
                startDate: CalendarDate(today.year, today.month, 1),
                categoryId: DefaultCategoryIds.food,
              ),
            )
            .value;
        await getIt<TransactionRepository>()
            .createTransaction(
              TransactionDraft(
                type: TransactionType.expense,
                accountId: bank,
                categoryId: DefaultCategoryIds.food,
                amountMinor: 60000,
                description: 'Party',
                date: today,
              ),
            )
            .value;
        await getIt<BudgetAlertService>().sync();
      },
    );
    final alert = phone().shown.values.single;
    expect(alert.title, 'Food budget is over the limit');

    phone().opened.add(alert.payload!);
    await tester.pumpAndSettle();
    expect(title('Budgets'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Budgets this month'), findsOneWidget);
    expect(find.text('₹100.00 over the limit'), findsOneWidget);
    expect(find.text('120%'), findsOneWidget);
    await tapText(tester, 'Food');
    expect(title('Budgets'), findsOneWidget);
  });

  testWidgets('a new salary has a reminder that can be turned off', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile, prepare: addAccount);
    await open(tester, '/income/sources/new?type=salary');
    await tester.enterText(field('Employer'), 'Acme');
    await tester.enterText(field('Expected amount'), '50000');
    await tester.pumpAndSettle();
    for (final (label, day) in [('Arrives from', 1), ('Arrives by', 3)]) {
      final dropdown = find.widgetWithText(
        DropdownButtonFormField<String>,
        label,
      );
      await tester.ensureVisible(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Day $day').last);
      await tester.pumpAndSettle();
    }
    await tapText(tester, 'Save');
    expect(phone().permissionRequests, 1);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    final plans = getIt<IncomeSourceRepository>();
    final saved = (await plans.getPlans().value).single;
    expect(saved.schedule!.reminderEnabled, isTrue);

    await open(tester, '/income/sources/${saved.source.id}/edit');
    await tapText(tester, 'Remind me');
    await tapText(tester, 'Save');
    final changed = (await plans.getPlans().value).single;
    expect(changed.schedule!.reminderEnabled, isFalse);
    expect(phone().permissionRequests, 1);
  });
}
