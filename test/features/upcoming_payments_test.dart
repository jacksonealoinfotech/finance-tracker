import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../core/database/test_database.dart' show ResultExpectations;
import 'app_launcher.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  final today = CalendarDate.today();

  /// One payment in each group, at its edge, and one that is too far away.
  Future<void> addPayments() async {
    final account = await getIt<AccountRepository>()
        .createAccount(const AccountDraft(name: 'Bank', type: AccountType.bank))
        .value;
    for (final (name, days, amountMinor, hasReminder) in [
      ('Rent', -1, 100000, true),
      ('Internet', 0, 20000, false),
      ('Phone', 7, 3000, true),
      ('Gym', 8, 4000, true),
      ('Insurance', 30, 50000, true),
      ('Cloud', 31, 600, true),
    ]) {
      await getIt<RecurringScheduleRepository>()
          .createSchedule(
            RecurringScheduleDraft(
              name: name,
              type: ScheduleType.expense,
              category: ScheduleCategory.other,
              amountMinor: amountMinor,
              accountId: account.id,
              frequency: ScheduleFrequency.yearly,
              startDate: today.addDays(days),
              reminderDaysBefore: 3,
              reminderEnabled: hasReminder,
            ),
          )
          .value;
    }
  }

  Future<void> openPayments(WidgetTester tester) async {
    GoRouter.of(MessengerService.rootNavigatorKey.currentContext!)
        .push<void>('/payments')
        .ignore();
    await tester.pumpAndSettle();
  }

  /// A tall screen, so that the whole list is built.
  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 1600);
  }

  testWidgets('payments are grouped, added up and leave when paid', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile, prepare: addPayments);
    useTallScreen(tester);
    await openPayments(tester);

    Finder inGroup(String title, String name) => find.descendant(
      of: find.ancestor(
        of: find.text(title),
        matching: find.byWidgetPredicate(
          (widget) => '${widget.runtimeType}' == 'CardGroup',
        ),
      ),
      matching: find.text(name),
    );
    expect(inGroup('Overdue payments', 'Rent'), findsOneWidget);
    expect(inGroup('Pending payments', 'Internet'), findsOneWidget);
    expect(inGroup('Pending payments', 'Phone'), findsOneWidget);
    expect(inGroup('Pending payments', 'Gym'), findsNothing);
    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('Insurance'), findsOneWidget);
    expect(find.text('Cloud'), findsNothing);

    expect(find.text('₹1,770.00'), findsOneWidget);
    expect(find.text('₹230.00'), findsOneWidget);
    expect(find.text('₹540.00'), findsOneWidget);

    expect(find.text('Due today\nReminder: Off'), findsOneWidget);
    expect(find.textContaining('Reminder: 3 days before'), findsNWidgets(3));

    await tapText(tester, 'Rent');
    await tapText(tester, 'Mark as paid');
    expect(find.text('Overdue payments'), findsNothing);
    expect(find.text('₹770.00'), findsOneWidget);
  });

  testWidgets('says when reminders are off and leads to the switch', (
    tester,
  ) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await addPayments();
        await getIt<SettingsRepository>()
            .saveSetting(SettingKeys.paymentReminders, 'false')
            .value;
      },
    );
    useTallScreen(tester);
    await openPayments(tester);
    expect(find.textContaining('Reminder: '), findsNothing);
    await tapText(tester, 'Payment reminders are off');
    await tapText(tester, 'Payment reminders');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Payment reminders are off'), findsNothing);
    expect(find.textContaining('Reminder: 3 days before'), findsNWidgets(3));
  });
}
