import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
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

  late String occurrenceId;
  late String scheduleId;

  Future<String> addAccount() async {
    final account = await getIt<AccountRepository>()
        .createAccount(
          const AccountDraft(
            name: 'HDFC',
            type: AccountType.bank,
            openingBalanceMinor: 1000000,
          ),
        )
        .value;
    return account.id;
  }

  /// 14 of 24 installments are paid and the next is due today.
  Future<void> addLoan() async {
    final accountId = await addAccount();
    final schedules = getIt<RecurringScheduleRepository>();
    final loan = await schedules
        .createSchedule(
          RecurringScheduleDraft(
            name: 'Bike loan',
            type: ScheduleType.expense,
            category: ScheduleCategory.emi,
            amountMinor: 350000,
            accountId: accountId,
            frequency: ScheduleFrequency.monthly,
            startDate: CalendarDate.today(),
            totalInstallments: 24,
            installmentsPaidBefore: 14,
          ),
        )
        .value;
    scheduleId = loan.id;
    occurrenceId =
        (await schedules.getOccurrences(scheduleId: loan.id).value).first.id;
  }

  testWidgets('add an EMI that is already running', (tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: addAccount);
    await open(tester, '/emi');
    expect(find.text('No EMIs yet'), findsOneWidget);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(field('Loan name'), 'Car loan');
    await tester.enterText(field('Monthly installment'), '9000');
    await tester.enterText(field('Total installments'), '12');
    await tester.enterText(field('Already paid'), '12');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(find.text('Must be less than the total'), findsOneWidget);
    await tester.enterText(field('Already paid'), '2');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');

    expect(title('EMIs'), findsOneWidget);
    expect(phone().permissionRequests, 1);
    expect(find.text('₹9,000.00'), findsOneWidget);
    expect(find.text('₹90,000.00'), findsOneWidget);
    expect(find.textContaining('2 of 12 paid'), findsOneWidget);
  });

  testWidgets('pay an installment, then undo it', (tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: addLoan);
    await tapText(tester, 'Schedules');
    await tapText(tester, 'Bike loan');
    expect(title('Confirm payment'), findsOneWidget);
    expect(find.text('15 of 24'), findsOneWidget);
    await tapText(tester, 'Mark as paid');
    await waitForMessage(tester);

    await tapText(tester, 'EMIs');
    expect(find.textContaining('15 of 24 paid'), findsOneWidget);
    await tapText(tester, 'Bike loan');
    await tapText(tester, 'All payments');
    expect(find.text('14 paid earlier'), findsOneWidget);
    await tester.tap(find.textContaining('Installment 15 of 24'));
    await tester.pumpAndSettle();
    expect(title('Transaction details'), findsOneWidget);
    await tapText(tester, 'Delete transaction');
    await tapText(tester, 'Delete');
    expect(title('All payments'), findsOneWidget);
    expect(find.text('Installment 15 of 24'), findsOneWidget);
  });

  testWidgets('skip an installment and undo it later', (tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: addLoan);
    await open(tester, '/payments/$occurrenceId/confirm');
    await tapText(tester, 'Skip this payment');
    await waitForMessage(tester);
    await open(tester, '/payments/$occurrenceId/confirm');
    expect(find.text('This payment was skipped'), findsOneWidget);
    await tapText(tester, 'Undo skip');
    expect(find.text('Mark as paid'), findsOneWidget);
  });

  testWidgets('edit, stop and restart a paid EMI', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await addLoan();
        await getIt<RecurringScheduleRepository>()
            .confirmOccurrence(occurrenceId)
            .value;
      },
    );
    await open(tester, '/emi/$scheduleId');
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Next due date'), findsNothing);
    await tester.enterText(field('Monthly installment'), '4000');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(find.text('₹36,000.00'), findsOneWidget);
    await waitForMessage(tester);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsNothing);
    await tapText(tester, 'Stop');
    await tester.tap(find.text('Stop').last);
    await tester.pumpAndSettle();
    await waitForMessage(tester);
    expect(find.text('Confirm next payment'), findsNothing);
    await tapText(tester, 'Start again');
    await tester.tap(find.text('Start again').last);
    await tester.pumpAndSettle();
    expect(find.text('Confirm next payment'), findsOneWidget);
  });

  testWidgets('add and delete a quarterly bill', (tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: addAccount);
    await open(tester, '/recurring');
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(field('Expense name'), 'Fibre');
    await tester.enterText(field('Amount'), '3000');
    await tester.pumpAndSettle();
    await choose(tester, 'Category', 'Internet');
    await choose(tester, 'How often', 'Every 3 months');
    await choose(tester, 'Remind me', 'Off');
    await tapText(tester, 'Save');
    expect(phone().permissionRequests, 0);
    expect(find.text('₹1,000.00'), findsOneWidget);
    expect(find.textContaining('Every 3 months'), findsOneWidget);
    await waitForMessage(tester);

    await tapText(tester, 'Fibre');
    expect(title('Recurring expense'), findsOneWidget);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Delete');
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('No recurring expenses yet'), findsOneWidget);
  });

  testWidgets('notifications and the calendar show real payments', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile, prepare: addLoan);
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Due today'), findsOneWidget);
    await tester.tap(find.byTooltip('Reminder settings'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Income reminders');
    expect(phone().permissionRequests, 0);
    await tapText(tester, 'Income reminders');
    expect(phone().permissionRequests, 1);

    await open(tester, '/calendar');
    await tester.scrollUntilVisible(
      find.text('Bike loan'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Bike loan'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, 800));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Next month'), findsOneWidget);
  });

  testWidgets('a tapped reminder opens its payment', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await addLoan();
        // This tap starts the app, so it waits for the splash screen.
        phone().opened.add('/payments/$occurrenceId/confirm');
      },
    );
    expect(title('Confirm payment'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(title('Hello, Ravi'), findsOneWidget);

    phone().opened.add('/payments/$occurrenceId/confirm');
    await tester.pumpAndSettle();
    expect(title('Confirm payment'), findsOneWidget);
  });

  testWidgets('pages fit a small phone with larger text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, savedProfile: savedProfile, prepare: addLoan);
    for (final path in [
      '/emi',
      '/emi/$scheduleId',
      '/emi/$scheduleId/edit',
      '/schedules/$scheduleId/payments',
      '/payments/$occurrenceId/confirm',
      '/payments',
      '/calendar',
      '/notifications',
      '/emi/new',
      '/recurring/new',
    ]) {
      await open(tester, path);
      expect(find.text('Something went wrong'), findsNothing, reason: path);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
  });
}
