import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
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

  final today = CalendarDate.today();
  late String accountId;

  Future<void> addAccount() async {
    final account = await getIt<AccountRepository>()
        .createAccount(const AccountDraft(name: 'Bank', type: AccountType.bank))
        .value;
    accountId = account.id;
  }

  Future<String> addSchedule(
    String name,
    ScheduleType type,
    ScheduleCategory category,
  ) async {
    final saved = await getIt<RecurringScheduleRepository>()
        .createSchedule(
          RecurringScheduleDraft(
            name: name,
            type: type,
            category: category,
            amountMinor: 100000,
            accountId: accountId,
            frequency: ScheduleFrequency.monthly,
            startDate: today,
            totalInstallments: category == ScheduleCategory.emi ? 12 : null,
          ),
        )
        .value;
    return saved.id;
  }

  Future<void> addExpense(CalendarDate date) => getIt<TransactionRepository>()
      .createTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          accountId: accountId,
          categoryId: DefaultCategoryIds.food,
          amountMinor: 2500,
          description: 'Lunch',
          date: date,
        ),
      )
      .value;

  Future<void> openCalendar(WidgetTester tester) async {
    GoRouter.of(MessengerService.rootNavigatorKey.currentContext!)
        .push<void>('/calendar')
        .ignore();
    await tester.pumpAndSettle();
  }

  String dayLabel(CalendarDate date, [List<String> marks = const []]) =>
      [Formatters.formatDate(date.toDateTime()), ...marks].join(', ');

  Future<void> scrollTo(WidgetTester tester, String text) =>
      tester.scrollUntilVisible(
        find.text(text),
        100,
        scrollable: find.byType(Scrollable).last,
      );

  testWidgets('a day shows its salary, EMI, bill and transaction', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    late String salaryId;
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await addAccount();
        salaryId = await addSchedule(
          'Acme salary',
          ScheduleType.income,
          ScheduleCategory.salary,
        );
        await addSchedule(
          'Bike loan',
          ScheduleType.expense,
          ScheduleCategory.emi,
        );
        await addSchedule(
          'Flat rent',
          ScheduleType.expense,
          ScheduleCategory.rent,
        );
        await addExpense(today);
      },
    );
    await openCalendar(tester);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel(RegExp('${dayLabel(today)}, ')))
          .label,
      allOf(
        contains('Transaction'),
        contains('Income due'),
        contains('EMI due'),
        contains('Recurring due'),
      ),
    );
    for (final name in ['Acme salary', 'Bike loan', 'Flat rent', 'Lunch']) {
      await scrollTo(tester, name);
    }

    // Once confirmed, the salary is a transaction and no longer due.
    final schedules = getIt<RecurringScheduleRepository>();
    final salary = await schedules
        .getOccurrences(scheduleId: salaryId, from: today, to: today)
        .value;
    await schedules.confirmOccurrence(salary.single.id).value;
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.bySemanticsLabel(RegExp('${dayLabel(today)}, ')))
          .label,
      isNot(contains('Income due')),
    );
    await scrollTo(tester, '+₹1,000.00');
    expect(find.text('Acme salary'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('other months show their own transactions', (tester) async {
    final semantics = tester.ensureSemantics();
    final twoMonthsAgo = CalendarDate(today.year, today.month - 2, 1);
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await addAccount();
        await addExpense(twoMonthsAgo);
        await addExpense(twoMonthsAgo.addDays(-1));
      },
    );
    await openCalendar(tester);
    await scrollTo(tester, 'Nothing on this day');
    await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
    await tester.pumpAndSettle();

    // Two quick taps still select a day in the month on screen.
    await tester.tap(find.byTooltip('Previous month'));
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(
      find.text(Formatters.formatMonth(twoMonthsAgo.toDateTime())),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(dayLabel(twoMonthsAgo, ['Transaction'])),
      findsOneWidget,
    );
    await scrollTo(tester, 'Lunch');

    await tester.tap(find.text('Lunch'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Transaction details'),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
