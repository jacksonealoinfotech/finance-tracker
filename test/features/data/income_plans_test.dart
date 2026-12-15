import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/error/failure.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/database/test_database.dart';

void main() {
  late TestDatabase db;
  late String accountId;

  setUp(() async {
    db = TestDatabase(); // Today is 2026-01-10.
    accountId = await db.addAccount();
  });

  IncomeSourceDraft draft({
    IncomeSourceType type = IncomeSourceType.salary,
    int? amountMinor = 5000000,
  }) => IncomeSourceDraft(
    name: 'Acme',
    type: type,
    defaultAmountMinor: amountMinor,
    accountId: accountId,
  );

  IncomeScheduleDraft monthly({int from = 28, int to = 3}) =>
      IncomeScheduleDraft(
        frequency: ScheduleFrequency.monthly,
        startDate: CalendarDate(2026, 1, 1),
        expectedStartDay: from,
        expectedEndDay: to,
      );

  Future<IncomePlan> plan(String id) => db.incomeSources.getPlan(id).value;

  test('a salary prepares its payments, without recording income', () async {
    final source = await db.incomeSources
        .createSource(draft(), schedule: monthly())
        .value;
    expect(source.isRecurring, isTrue);

    final saved = await plan(source.id);
    expect(saved.schedule!.category, ScheduleCategory.salary);
    expect(
      [for (final o in saved.upcoming) '${o.scheduledDate}'],
      ['2026-01-28', '2026-02-28', '2026-03-28', '2026-04-28'],
    );
    expect(await db.balance(accountId), 0);

    db.today = CalendarDate(2026, 2, 1);
    await db.schedules
        .confirmOccurrence(saved.upcoming.first.id, actualAmountMinor: 5100000)
        .value;
    expect(await db.balance(accountId), 5100000);
    final income = (await db.transactions.getTransactions().value).single;
    expect(income.incomeSourceName, 'Acme');
    expect(income.transaction.categoryId, DefaultCategoryIds.salary);
    expect((await plan(source.id)).isInUse, isTrue);
  });

  test('repeating project income uses the project category', () async {
    final source = await db.incomeSources
        .createSource(
          draft(type: IncomeSourceType.project),
          schedule: IncomeScheduleDraft(
            frequency: ScheduleFrequency.weekly,
            startDate: CalendarDate(2026, 1, 9),
          ),
        )
        .value;
    final schedule = (await plan(source.id)).schedule!;
    expect(schedule.category, ScheduleCategory.other);
    expect(schedule.categoryId, DefaultCategoryIds.projectIncome);

    final due = await db.schedules
        .getDuePayments(type: ScheduleType.income, through: db.today)
        .value;
    expect(due.single.occurrence.status, OccurrenceStatus.overdue);
  });

  test('a schedule that cannot be saved leaves no source behind', () async {
    for (final attempt in [
      db.incomeSources.createSource(
        draft(amountMinor: null),
        schedule: monthly(),
      ),
      db.incomeSources.createSource(draft(), schedule: monthly(from: 40)),
    ]) {
      expect(await attempt.failure, isA<ValidationFailure>());
    }
    expect(await db.count(Tables.incomeSources), 0);
    expect(await db.count(Tables.recurringSchedules), 0);
  });

  test('a raise and a new pay day change only what is ahead', () async {
    final source = await db.incomeSources
        .createSource(draft(), schedule: monthly(from: 10, to: 12))
        .value;
    final first = (await plan(source.id)).upcoming.first;
    await db.schedules.confirmOccurrence(first.id).value;

    await db.incomeSources
        .updateSource(
          source.id,
          draft(amountMinor: 6000000),
          schedule: monthly(from: 15, to: 16),
        )
        .value;

    final next = (await plan(source.id)).upcoming.first;
    expect('${next.scheduledDate}', '2026-02-15');
    expect(next.expectedAmountMinor, 6000000);
    final confirmed = await db.schedules.getOccurrence(first.id).value;
    expect(confirmed.actualAmountMinor, 5000000);
    expect(await db.count(Tables.recurringSchedules), 1);
  });

  test('stop repeating, then repeat again', () async {
    final source = await db.incomeSources
        .createSource(draft(), schedule: monthly())
        .value;
    final stopped = await db.incomeSources
        .updateSource(source.id, draft())
        .value;
    expect(stopped.isRecurring, isFalse);
    expect((await plan(source.id)).schedule, isNull);
    expect(await db.count(Tables.scheduledOccurrences), 0);

    await db.incomeSources
        .updateSource(source.id, draft(), schedule: monthly())
        .value;
    expect((await plan(source.id)).upcoming, hasLength(4));
  });

  test('hiding a source stops its payments', () async {
    final source = await db.incomeSources
        .createSource(draft(), schedule: monthly())
        .value;
    await db.incomeSources.setSourceActive(source.id, isActive: false).value;
    expect(await db.incomeSources.getPlans().value, isEmpty);
    expect(await db.count(Tables.scheduledOccurrences), 0);
    expect((await plan(source.id)).source.isRecurring, isFalse);
  });

  test('only a source without income can be deleted', () async {
    final unused = await db.incomeSources
        .createSource(draft(), schedule: monthly())
        .value;
    await db.incomeSources.deleteSource(unused.id).value;
    expect(await db.count(Tables.recurringSchedules), 0);

    final used = await db.incomeSources
        .createSource(draft(), schedule: monthly())
        .value;
    final first = (await plan(used.id)).upcoming.first;
    await db.schedules.confirmOccurrence(first.id).value;
    expect(
      await db.incomeSources.deleteSource(used.id).failure,
      isA<ValidationFailure>(),
    );
    // The refused delete changed nothing.
    expect((await plan(used.id)).upcoming, hasLength(4));
  });
}
