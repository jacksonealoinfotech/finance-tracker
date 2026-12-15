import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/error/failure.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/services/occurrence_planner.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/database/test_database.dart';

void main() {
  RecurringScheduleDraft emi({
    String accountId = 'a',
    ScheduleFrequency frequency = ScheduleFrequency.monthly,
    String start = '2026-01-15',
    String? end,
    int? dueDay,
    int? installments,
    int amountMinor = 1250050,
  }) => RecurringScheduleDraft(
    name: 'Bike EMI',
    type: ScheduleType.expense,
    category: ScheduleCategory.emi,
    amountMinor: amountMinor,
    accountId: accountId,
    frequency: frequency,
    startDate: CalendarDate.parse(start),
    endDate: end == null ? null : CalendarDate.parse(end),
    dueDay: dueDay,
    totalInstallments: installments,
  );

  RecurringScheduleDraft salary({
    String accountId = 'a',
    int from = 28,
    int to = 3,
  }) => RecurringScheduleDraft(
    name: 'Salary',
    type: ScheduleType.income,
    category: ScheduleCategory.salary,
    amountMinor: 5000000,
    accountId: accountId,
    frequency: ScheduleFrequency.monthly,
    startDate: CalendarDate(2026, 1, 1),
    expectedStartDay: from,
    expectedEndDay: to,
  );

  group('OccurrencePlanner', () {
    List<String> dates(RecurringScheduleDraft schedule, String through) => [
      for (final planned in OccurrencePlanner.plan(
        schedule,
        through: CalendarDate.parse(through),
      ))
        '${planned.date}',
    ];

    test('day 31 uses the last day of short months', () {
      expect(dates(emi(start: '2027-12-31'), '2028-04-30'), [
        '2027-12-31',
        '2028-01-31',
        '2028-02-29',
        '2028-03-31',
        '2028-04-30',
      ]);
    });

    test('29 February falls on the 28th in other years', () {
      expect(
        dates(
          emi(start: '2028-02-29', frequency: ScheduleFrequency.yearly),
          '2032-12-31',
        ),
        ['2028-02-29', '2029-02-28', '2030-02-28', '2031-02-28', '2032-02-29'],
      );
    });

    test('weekly and daily', () {
      // 2026-01-15 is a Thursday, so the first Monday is the 19th.
      expect(
        dates(
          emi(frequency: ScheduleFrequency.weekly, dueDay: 1),
          '2026-02-02',
        ),
        ['2026-01-19', '2026-01-26', '2026-02-02'],
      );
      expect(dates(emi(frequency: ScheduleFrequency.daily), '2026-01-17'), [
        '2026-01-15',
        '2026-01-16',
        '2026-01-17',
      ]);
    });

    test('never starts early or goes past the end or last installment', () {
      expect(dates(emi(dueDay: 5), '2026-03-31'), ['2026-02-05', '2026-03-05']);
      expect(dates(emi(end: '2026-03-14'), '2030-01-01'), hasLength(2));
      expect(dates(emi(installments: 3), '2030-01-01'), hasLength(3));
    });

    test('a salary window can end in the next month', () {
      final schedule = salary();
      expect(
        OccurrencePlanner.lastDayOnTime(schedule, CalendarDate(2026, 1, 28)),
        CalendarDate(2026, 2, 3),
      );
      // Days 30 to 31 in February are both the 28th.
      expect(
        OccurrencePlanner.lastDayOnTime(
          salary(from: 30, to: 31),
          CalendarDate(2026, 2, 28),
        ),
        CalendarDate(2026, 2, 28),
      );
    });
  });

  group('repository', () {
    late TestDatabase db;
    late String accountId;

    setUp(() async {
      db = TestDatabase();
      accountId = await db.addAccount(openingBalanceMinor: 10000000);
    });

    Future<RecurringSchedule> create(RecurringScheduleDraft draft) =>
        db.schedules.createSchedule(draft).value;

    Future<List<ScheduledOccurrence>> occurrences() =>
        db.schedules.getOccurrences().value;

    Future<List<String>> summary() async => [
      for (final o in await occurrences())
        '${o.installmentNumber} ${o.scheduledDate} ${o.status.code}',
    ];

    test('running the generator again adds no duplicates', () async {
      await create(emi(accountId: accountId, installments: 6));
      final before = await occurrences();
      expect(before, hasLength(6));

      await db.schedules.refreshOccurrences().value;
      await db.schedules.refreshOccurrences().value;

      expect(await occurrences(), before);
    });

    test('the database refuses a second occurrence for a period', () async {
      await create(emi(accountId: accountId, installments: 1));
      final connection = await db.database.connection;
      final row = (await connection.query(Tables.scheduledOccurrences)).single;
      await expectLater(
        connection.insert(Tables.scheduledOccurrences, {...row, 'id': 'other'}),
        throwsA(isA<Exception>()),
      );
    });

    test('new occurrences appear as time passes', () async {
      await create(emi(accountId: accountId));
      final before = (await occurrences()).length;
      db.today = CalendarDate(2026, 3, 20);
      await db.schedules.refreshOccurrences().value;
      // January, February and March 2027.
      expect(await occurrences(), hasLength(before + 3));
    });

    test('pending and overdue payments never change the balance', () async {
      await create(emi(accountId: accountId, installments: 2));
      db.today = CalendarDate(2026, 1, 16);
      await db.schedules.refreshOccurrences().value;

      expect(await summary(), ['1 2026-01-15 overdue', '2 2026-02-15 pending']);
      expect(await db.balance(accountId), 10000000);
      expect(await db.count(Tables.transactions), 0);
    });

    test('due payments are unpaid expenses up to a day', () async {
      await create(salary(accountId: accountId));
      await create(
        emi(accountId: accountId, start: '2025-12-15', installments: 4),
      );
      Future<List<String>> due() async {
        final payments = await db.schedules
            .getDuePayments(
              type: ScheduleType.expense,
              through: CalendarDate(2026, 2, 15),
            )
            .value;
        return [
          for (final payment in payments)
            '${payment.name} ${payment.occurrence.scheduledDate}',
        ];
      }

      expect(await due(), [
        'Bike EMI 2025-12-15',
        'Bike EMI 2026-01-15',
        'Bike EMI 2026-02-15',
      ]);
      await db.schedules
          .confirmOccurrence((await occurrences()).first.id)
          .value;
      expect(await due(), hasLength(2));
    });

    test('a salary is overdue only after its last expected day', () async {
      await create(salary(accountId: accountId));
      Future<OccurrenceStatus> statusOn(CalendarDate day) async {
        db.today = day;
        await db.schedules.refreshOccurrences().value;
        return (await occurrences()).first.status;
      }

      expect(
        await statusOn(CalendarDate(2026, 2, 3)),
        OccurrenceStatus.pending,
      );
      expect(
        await statusOn(CalendarDate(2026, 2, 4)),
        OccurrenceStatus.overdue,
      );
    });

    test('confirming a salary records income once', () async {
      await create(salary(accountId: accountId));
      db.today = CalendarDate(2026, 1, 30);
      final id = (await occurrences()).first.id;

      final confirmed = await db.schedules
          .confirmOccurrence(id, actualAmountMinor: 5100000)
          .value;

      expect(confirmed.status, OccurrenceStatus.confirmed);
      expect(confirmed.actualAmountMinor, 5100000);
      expect(confirmed.actualDate, db.today);
      final transaction =
          (await db.transactions.getTransaction(confirmed.transactionId!).value)
              .transaction;
      expect(transaction.type, TransactionType.income);
      expect(transaction.categoryId, DefaultCategoryIds.salary);
      expect(transaction.scheduleOccurrenceId, id);
      expect(await db.balance(accountId), 15100000);

      expect(
        await db.schedules.confirmOccurrence(id).failure,
        isA<ValidationFailure>(),
      );
      expect(await db.count(Tables.transactions), 1);
    });

    test('paying an EMI records an expense, even when late', () async {
      await create(emi(accountId: accountId, installments: 2));
      db.today = CalendarDate(2026, 1, 20);
      await db.schedules.refreshOccurrences().value;
      final id = (await occurrences()).first.id;

      final paid = await db.schedules.confirmOccurrence(id).value;

      expect(paid.status, OccurrenceStatus.paid);
      expect(await db.balance(accountId), 10000000 - 1250050);
      final transaction =
          (await db.transactions.getTransaction(paid.transactionId!).value)
              .transaction;
      expect(transaction.categoryId, DefaultCategoryIds.emi);
    });

    test('a failed confirmation changes nothing', () async {
      await create(emi(accountId: accountId, installments: 1));
      final id = (await occurrences()).single.id;

      for (final attempt in [
        db.schedules.confirmOccurrence(id, accountId: 'missing'),
        db.schedules.confirmOccurrence(id, actualAmountMinor: 0),
        db.schedules.confirmOccurrence(id, date: db.today.addDays(1)),
      ]) {
        expect(await attempt.failure, isA<ValidationFailure>());
      }
      expect(await summary(), ['1 2026-01-15 pending']);
      expect(await db.count(Tables.transactions), 0);
    });

    test('editing or deleting the transaction updates the payment', () async {
      final schedule = await create(emi(accountId: accountId, installments: 2));
      final id = (await occurrences()).first.id;
      final paid = await db.schedules.confirmOccurrence(id).value;

      await db.transactions
          .updateTransaction(
            paid.transactionId!,
            TransactionDraft(
              type: TransactionType.expense,
              accountId: accountId,
              categoryId: DefaultCategoryIds.emi,
              amountMinor: 777,
              description: 'EMI',
              date: CalendarDate(2026, 1, 9),
            ),
          )
          .value;
      final edited = await db.schedules.getOccurrence(id).value;
      expect(edited.actualAmountMinor, 777);
      expect(edited.actualDate, CalendarDate(2026, 1, 9));

      await db.transactions.deleteTransaction(paid.transactionId!).value;
      final reopened = await db.schedules.getOccurrence(id).value;
      expect(reopened.status, OccurrenceStatus.pending);
      expect(reopened.transactionId, isNull);
      expect(await db.balance(accountId), 10000000);

      // The deleted transaction must not block changes or a new payment.
      await db.schedules
          .updateSchedule(
            schedule.id,
            emi(accountId: accountId, installments: 2, amountMinor: 900),
          )
          .value;
      await db.schedules
          .confirmOccurrence((await occurrences()).first.id)
          .value;
      expect(await db.balance(accountId), 10000000 - 900);
    });

    test('skip, cancel and reopen', () async {
      await create(emi(accountId: accountId, installments: 2));
      final [first, second] = await occurrences();

      await db.schedules.skipOccurrence(first.id).value;
      await db.schedules.cancelOccurrence(second.id).value;
      await db.schedules.refreshOccurrences().value;
      expect(await summary(), [
        '1 2026-01-15 skipped',
        '2 2026-02-15 cancelled',
      ]);
      expect(
        await db.schedules.confirmOccurrence(first.id).failure,
        isA<ValidationFailure>(),
      );
      await db.schedules.reopenOccurrence(first.id).value;
      await db.schedules.confirmOccurrence(first.id).value;
      expect(
        await db.schedules.reopenOccurrence(first.id).failure,
        isA<ValidationFailure>(),
      );
    });

    test('updating keeps paid installments and moves the rest', () async {
      final schedule = await create(emi(accountId: accountId, installments: 4));
      await db.schedules
          .confirmOccurrence((await occurrences()).first.id)
          .value;

      await db.schedules
          .updateSchedule(
            schedule.id,
            emi(accountId: accountId, dueDay: 20, installments: 3),
          )
          .value;
      expect(await summary(), [
        '1 2026-01-15 paid',
        '2 2026-02-20 pending',
        '3 2026-03-20 pending',
      ]);

      for (final invalid in [
        emi(accountId: accountId, start: '2026-01-16'),
        emi(accountId: accountId, frequency: ScheduleFrequency.weekly),
        // The first payment would move to February.
        emi(accountId: accountId, dueDay: 5),
      ]) {
        expect(
          await db.schedules.updateSchedule(schedule.id, invalid).failure,
          isA<ValidationFailure>(),
        );
      }
    });

    test('a new start or an earlier end leaves nothing behind', () async {
      final schedule = await create(
        emi(accountId: accountId, start: '2025-10-15', installments: 5),
      );
      expect(await summary(), [
        '1 2025-10-15 overdue',
        '2 2025-11-15 overdue',
        '3 2025-12-15 overdue',
        '4 2026-01-15 pending',
        '5 2026-02-15 pending',
      ]);

      await db.schedules
          .updateSchedule(
            schedule.id,
            emi(accountId: accountId, start: '2025-10-15', end: '2025-11-30'),
          )
          .value;
      expect(await summary(), ['1 2025-10-15 overdue', '2 2025-11-15 overdue']);

      await db.schedules
          .updateSchedule(
            schedule.id,
            emi(accountId: accountId, start: '2026-02-01', installments: 1),
          )
          .value;
      expect(await summary(), ['1 2026-02-01 pending']);
    });

    test('stopping removes what is ahead, starting brings it back', () async {
      final schedule = await create(
        emi(accountId: accountId, start: '2025-12-15', installments: 3),
      );
      await db.schedules.setScheduleActive(schedule.id, isActive: false).value;
      await db.schedules.refreshOccurrences().value;
      expect(await summary(), ['1 2025-12-15 overdue']);

      await db.schedules.setScheduleActive(schedule.id, isActive: true).value;
      expect(await occurrences(), hasLength(3));
    });

    test('wiping works when payments and transactions are linked', () async {
      await create(emi(accountId: accountId, installments: 2));
      await db.schedules
          .confirmOccurrence((await occurrences()).first.id)
          .value;
      await db.database.wipeAllData();
      expect(await db.count(Tables.scheduledOccurrences), 0);
      expect(await db.count(Tables.transactions), 0);
    });
  });
}
