import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/error/failure.dart';
import 'package:finanace_tracker/core/security/redacting_logger.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/expense_plan.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/services/payment_reminder_service.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talker/talker.dart';

import '../../core/database/test_database.dart';
import '../fake_notifications.dart';

void main() {
  late TestDatabase db;
  late String accountId;

  setUp(() async {
    db = TestDatabase();
    accountId = await db.addAccount(openingBalanceMinor: 10000000);
  });

  RecurringScheduleDraft loan({
    int total = 24,
    int paidBefore = 0,
    int amountMinor = 1000,
    String start = '2026-01-15',
  }) => RecurringScheduleDraft(
    name: 'Bike loan',
    type: ScheduleType.expense,
    category: ScheduleCategory.emi,
    amountMinor: amountMinor,
    accountId: accountId,
    frequency: ScheduleFrequency.monthly,
    startDate: CalendarDate.parse(start),
    totalInstallments: total,
    installmentsPaidBefore: paidBefore,
    lenderName: ' HDFC ',
  );

  RecurringScheduleDraft bill({
    ScheduleFrequency frequency = ScheduleFrequency.monthly,
    int interval = 1,
    int reminderDays = 1,
    bool hasReminder = true,
  }) => RecurringScheduleDraft(
    name: 'Internet',
    type: ScheduleType.expense,
    category: ScheduleCategory.other,
    categoryId: DefaultCategoryIds.internet,
    amountMinor: 1200,
    accountId: accountId,
    frequency: frequency,
    intervalCount: interval,
    startDate: CalendarDate(2026, 1, 31),
    reminderDaysBefore: reminderDays,
    reminderEnabled: hasReminder,
  );

  Future<String> create(RecurringScheduleDraft draft) async =>
      (await db.schedules.createSchedule(draft).value).id;

  Future<ExpensePlan> plan(String id) => db.schedules.getExpensePlan(id).value;

  Future<List<ScheduledOccurrence>> occurrences(String id) =>
      db.schedules.getOccurrences(scheduleId: id).value;

  test('a new loan has every installment, even after a year', () async {
    final id = await create(loan());
    final items = await occurrences(id);
    expect(items, hasLength(24));
    expect(items.last.scheduledDate, CalendarDate(2027, 12, 15));
    final created = await plan(id);
    expect(created.schedule.lenderName, 'HDFC');
    expect(created.remainingAmountMinor, 24000);
    expect(created.transactionCategory.id, DefaultCategoryIds.emi);
  });

  test('a running loan continues after the paid installments', () async {
    final id = await create(loan(paidBefore: 14));
    final items = await occurrences(id);
    expect(items.map((o) => o.installmentNumber), [
      for (var i = 15; i <= 24; i++) i,
    ]);

    await db.schedules.confirmOccurrence(items.first.id).value;
    await db.schedules.skipOccurrence(items[1].id).value;
    final current = await plan(id);
    expect(current.paidInstallments, 15);
    expect(current.remainingInstallments, 8);
    expect(current.remainingAmountMinor, 8000);
    expect(current.progress, 16 / 24);

    // Earlier installments are fixed once a payment is recorded.
    expect(
      await db.schedules.updateSchedule(id, loan(paidBefore: 13)).failure,
      isA<ValidationFailure>(),
    );
    expect(
      await db.schedules.deleteSchedule(id).failure,
      isA<ValidationFailure>(),
    );
    expect(await occurrences(id), hasLength(10));
  });

  test('earlier installments can be corrected before a payment', () async {
    final id = await create(loan(paidBefore: 14));
    await db.schedules.updateSchedule(id, loan(paidBefore: 20)).value;
    final items = await occurrences(id);
    expect(items.map((o) => o.installmentNumber), [21, 22, 23, 24]);
    for (final attempt in [
      db.schedules.updateSchedule(id, loan(paidBefore: 24)),
      db.schedules.createSchedule(loan(paidBefore: 24)),
    ]) {
      expect(await attempt.failure, isA<ValidationFailure>());
    }
  });

  test('a new amount changes what is left, not what is overdue', () async {
    final id = await create(loan(total: 3, start: '2025-12-15'));
    await db.schedules
        .updateSchedule(
          id,
          loan(total: 3, start: '2025-12-15', amountMinor: 2000),
        )
        .value;
    expect((await plan(id)).remainingAmountMinor, 1000 + 2 * 2000);
  });

  test('a stopped loan still shows what is left', () async {
    final id = await create(loan(total: 5));
    await db.schedules.setScheduleActive(id, isActive: false).value;
    final stopped = await plan(id);
    expect(stopped.upcoming, isEmpty);
    expect(stopped.isComplete, isFalse);
    expect(stopped.remainingAmountMinor, 5000);
  });

  test('every three months, at the end of short months too', () async {
    final id = await create(bill(interval: 3));
    expect((await occurrences(id)).map((o) => '${o.scheduledDate}'), [
      '2026-01-31',
      '2026-04-30',
      '2026-07-31',
      '2026-10-31',
    ]);
    final quarterly = await plan(id);
    expect(quarterly.schedule.monthlyAmountMinor, 400);
    expect(bill(frequency: ScheduleFrequency.yearly).monthlyAmountMinor, 100);
    expect(bill(frequency: ScheduleFrequency.weekly).monthlyAmountMinor, 5200);
  });

  test('EMIs and other expenses are listed apart, without income', () async {
    await create(loan());
    final id = await create(bill());
    await create(
      RecurringScheduleDraft(
        name: 'Salary',
        type: ScheduleType.income,
        category: ScheduleCategory.salary,
        amountMinor: 1,
        accountId: accountId,
        frequency: ScheduleFrequency.monthly,
        startDate: CalendarDate(2026, 1, 1),
      ),
    );
    Future<List<String>> names({required bool isEmi}) async => [
      for (final plan in await db.schedules.getExpensePlans(isEmi: isEmi).value)
        plan.schedule.name,
    ];
    expect(await names(isEmi: true), ['Bike loan']);
    expect(await names(isEmi: false), ['Internet']);

    await db.schedules.deleteSchedule(id).value;
    expect(await names(isEmi: false), isEmpty);
  });

  test('undoing a skip of a late payment makes it overdue again', () async {
    final id = await create(loan(total: 2, start: '2025-12-15'));
    final first = (await occurrences(id)).first.id;
    await db.schedules.skipOccurrence(first).value;
    expect(
      (await db.schedules.reopenOccurrence(first).value).status,
      OccurrenceStatus.overdue,
    );
  });

  group('reminders', () {
    late FakeNotifications phone;
    late PaymentReminderService reminders;
    var now = DateTime(2026, 1, 10, 12);

    setUp(() {
      now = DateTime(2026, 1, 10, 12);
      phone = FakeNotifications();
      reminders = PaymentReminderService(
        db.schedules,
        db.settings,
        phone,
        RedactingLogger(Talker()),
        db.debts,
        now: () => now,
      );
    });

    List<String> titles() {
      final all = phone.scheduled.values.toList()
        ..sort((a, b) => a.at.compareTo(b.at));
      return [for (final item in all) item.title];
    }

    test('can hide what they are about', () async {
      await create(loan(total: 1));
      await reminders.sync();
      final ids = phone.scheduled.keys.toSet();
      await db.settings
          .saveSetting(SettingKeys.hideNotificationDetails, 'true')
          .value;
      await reminders.sync();
      // The same reminders, so none is left with the old text.
      expect(phone.scheduled.keys.toSet(), ids);
      expect(titles().toSet(), {'Payment reminder'});
      expect(
        {for (final item in phone.scheduled.values) item.body},
        {'Open the app to see the details.'},
      );
    });

    test('come at 9:00 on the chosen day and open the payment', () async {
      final id = await create(loan(total: 1));
      await reminders.sync();
      expect(titles(), ['Bike loan is due tomorrow', 'Bike loan is overdue']);
      final item = phone.scheduled.values.firstWhere(
        (item) => item.title == 'Bike loan is due tomorrow',
      );
      expect(item.body, contains('₹10.00 from Bank'));
      expect(item.at, DateTime(2026, 1, 14, 9));
      final occurrence = (await occurrences(id)).single;
      expect(item.payload, '/payments/${occurrence.id}/confirm');
    });

    test('use the due day when the chosen day has passed', () async {
      await create(loan(total: 1));
      now = DateTime(2026, 1, 14, 9);
      await reminders.sync();
      expect(titles(), ['Bike loan is due today', 'Bike loan is overdue']);
      now = DateTime(2026, 1, 15, 9);
      await reminders.sync();
      expect(titles(), ['Bike loan is overdue']);
    });

    test('come once more on the day after the due day', () async {
      final id = await create(loan(total: 1));
      db.today = CalendarDate(2026, 1, 16);
      await db.schedules.refreshOccurrences().value;
      now = DateTime(2026, 1, 16, 8);
      await reminders.sync();
      final item = phone.scheduled.values.single;
      expect(item.title, 'Bike loan is overdue');
      expect(item.at, DateTime(2026, 1, 16, 9));
      final occurrence = (await occurrences(id)).single;
      expect(occurrence.status, OccurrenceStatus.overdue);
      expect(item.payload, '/payments/${occurrence.id}/confirm');

      now = DateTime(2026, 1, 16, 9);
      await reminders.sync();
      expect(titles(), isEmpty);
    });

    test('disappear when paid, skipped, stopped or switched off', () async {
      final id = await create(loan(total: 4));
      final items = await occurrences(id);
      await reminders.sync();
      expect(titles(), hasLength(8));

      await db.schedules.confirmOccurrence(items[0].id).value;
      await db.schedules.skipOccurrence(items[1].id).value;
      await reminders.sync();
      expect(titles(), hasLength(4));

      await db.settings
          .saveSetting(SettingKeys.paymentReminders, 'false')
          .value;
      await reminders.sync();
      expect(titles(), isEmpty);
      await db.settings.saveSetting(SettingKeys.paymentReminders, 'true').value;
      await reminders.sync();
      expect(titles(), hasLength(4));

      await db.schedules.setScheduleActive(id, isActive: false).value;
      await reminders.sync();
      expect(titles(), isEmpty);
    });

    test('follow the setting of each payment and stay within limits', () async {
      await create(bill(hasReminder: false));
      await reminders.sync();
      expect(titles(), isEmpty);
      await create(loan(total: 200));
      await create(bill(frequency: ScheduleFrequency.weekly, reminderDays: 3));
      await reminders.sync();
      expect(phone.scheduled, hasLength(50));
      expect(titles(), contains('Internet is due in 3 days'));
    });

    test('for income come on the day, until turned off', () async {
      await create(
        RecurringScheduleDraft(
          name: 'Acme',
          type: ScheduleType.income,
          category: ScheduleCategory.salary,
          amountMinor: 100,
          accountId: accountId,
          frequency: ScheduleFrequency.monthly,
          startDate: CalendarDate(2026, 1, 28),
          totalInstallments: 1,
        ),
      );
      await reminders.sync();
      expect(titles(), ['Acme is expected today']);
      expect(phone.scheduled.values.single.at, DateTime(2026, 1, 28, 9));
      await db.settings.saveSetting(SettingKeys.salaryReminders, 'false').value;
      await reminders.sync();
      expect(titles(), isEmpty);
    });

    test('update after a change once started', () async {
      reminders.start();
      addTearDown(reminders.dispose);
      await create(loan(total: 1));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await reminders.sync();
      expect(titles(), hasLength(2));
    });
  });
}
