import 'dart:convert';

import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/security/redacting_logger.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/insights/data/datasources/insights_local_data_source.dart';
import 'package:finanace_tracker/features/reports/data/reports_repository_impl.dart';
import 'package:finanace_tracker/features/reports/domain/financial_report.dart';
import 'package:finanace_tracker/features/reports/domain/reports_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/services/payment_reminder_service.dart';
import 'package:finanace_tracker/features/transactions/data/datasources/transaction_local_data_source.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talker/talker.dart';

import '../../core/database/test_database.dart';
import '../fake_notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TestDatabase db;
  late String bank;
  final january = CalendarDate(2026, 1, 10);

  setUp(() async {
    db = TestDatabase();
    bank = await db.addAccount(openingBalanceMinor: 100000);
  });

  Future<FamilyMember> addMember(String name) => db.family
      .createMember(
        FamilyMemberDraft(name: name, relation: FamilyRelation.other),
      )
      .value;

  Future<FinanceTransaction> add(
    TransactionType type,
    int amountMinor, {
    String? memberId,
  }) => db.transactions
      .createTransaction(
        TransactionDraft(
          type: type,
          accountId: bank,
          categoryId: type == TransactionType.income
              ? DefaultCategoryIds.salary
              : DefaultCategoryIds.food,
          amountMinor: amountMinor,
          description: 'Entry',
          date: january,
          memberId: memberId,
        ),
      )
      .value;

  Future<TransactionTotals> totals() => db.transactions
      .getTotals(
        from: CalendarDate(2026, 1, 1),
        to: CalendarDate(2026, 1, 31),
        currencyCode: 'INR',
      )
      .value;

  group('family', () {
    Future<List<(String, int, int)>> people() async => [
      for (final person
          in await db.family
              .getTotals(
                from: CalendarDate(2026, 1, 1),
                to: CalendarDate(2026, 1, 31),
                currencyCode: 'INR',
              )
              .value)
        (person.name, person.incomeMinor, person.expenseMinor),
    ];

    test('income and expenses are split between the people', () async {
      final mom = await addMember('Mom');
      final dad = await addMember('Dad');
      await add(TransactionType.income, 5000);
      await add(TransactionType.income, 3000, memberId: dad.id);
      final lunch = await add(TransactionType.expense, 700, memberId: mom.id);
      await add(TransactionType.expense, 200, memberId: dad.id);

      expect(await people(), [
        ('Me', 5000, 0),
        ('Dad', 3000, 200),
        ('Mom', 0, 700),
      ]);

      await db.transactions.deleteTransaction(lunch.id).value;
      expect((await people()).last, ('Mom', 0, 0));
    });

    test('transactions can be filtered by person', () async {
      final mom = await addMember('Mom');
      final cash = await db.addAccount(name: 'Cash');
      await add(TransactionType.expense, 1);
      await add(TransactionType.expense, 2, memberId: mom.id);
      await db.transactions
          .createTransfer(
            TransferDraft(
              fromAccountId: bank,
              toAccountId: cash,
              amountMinor: 3,
              date: january,
            ),
          )
          .value;

      Future<List<(int, String?)>> of(TransactionFilter filter) async => [
        for (final entry
            in await db.transactions.getTransactions(filter: filter).value)
          (entry.transaction.amountMinor, entry.memberName),
      ];
      expect(await of(TransactionFilter(memberId: mom.id)), [(2, 'Mom')]);
      expect(await of(const TransactionFilter(memberId: selfMemberId)), [
        (1, null),
      ]);
      expect(await of(const TransactionFilter(searchText: 'mom')), [
        (2, 'Mom'),
      ]);
    });

    test(
      'salary and bills keep their member when they are confirmed',
      () async {
        final dad = await addMember('Dad');
        final source = await db.incomeSources
            .createSource(
              IncomeSourceDraft(
                name: 'Factory',
                type: IncomeSourceType.salary,
                defaultAmountMinor: 9000,
                accountId: bank,
                memberId: dad.id,
              ),
              schedule: IncomeScheduleDraft(
                frequency: ScheduleFrequency.monthly,
                startDate: january,
              ),
            )
            .value;
        expect(source.memberId, dad.id);
        final due = await db.schedules.getDuePayments(through: january).value;
        await db.schedules.confirmOccurrence(due.single.occurrence.id).value;

        expect((await people()).last, ('Dad', 9000, 0));
      },
    );

    test('a member with records can be hidden but not deleted', () async {
      final mom = await addMember('Mom');
      final dad = await addMember('Dad');
      await add(TransactionType.expense, 700, memberId: mom.id);

      expect(await db.family.isInUse(mom.id).value, isTrue);
      await db.family.deleteMember(mom.id).failure;
      await db.family.setMemberActive(mom.id, isActive: false).value;
      expect(await db.family.getMembers().value, [dad]);
      expect((await people()).last, ('Mom', 0, 700));

      expect(await db.family.isInUse(dad.id).value, isFalse);
      await db.family.deleteMember(dad.id).value;
      expect(await db.count(Tables.familyMembers), 1);
    });

    test('reports list members, and leave them out when unused', () async {
      final reports = ReportsRepositoryImpl(
        db.database,
        const InsightsLocalDataSource(),
        const TransactionLocalDataSource(),
      );
      Future<FinancialReport> report() => reports
          .getReport(
            period: ReportPeriod.containing(ReportKind.monthly, january),
            today: january,
            preferredCurrency: 'INR',
          )
          .value;
      await add(TransactionType.expense, 300);
      expect((await report()).members(TransactionType.expense), isEmpty);

      final mom = await addMember('Mom');
      await add(TransactionType.expense, 700, memberId: mom.id);
      final withMom = await report();
      expect(
        [
          for (final share in withMom.members(TransactionType.expense))
            (share.name, share.amountMinor),
        ],
        [('Mom', 700), ('Me', 300)],
      );
      expect(withMom.members(TransactionType.income), isEmpty);
      // The same category stays one line.
      expect(withMom.categories(TransactionType.expense), hasLength(1));

      final file = await reports
          .createFile(withMom, ReportFormat.transactionsCsv)
          .value;
      expect(utf8.decode(file.bytes), contains('7.00,INR,,Mom\r\n'));
    });
  });

  group('debts', () {
    Future<Debt> borrow({
      int amountMinor = 50000,
      String? accountId,
      int paid = 0,
      CalendarDate? due,
      String? memberId,
    }) => db.debts
        .createDebt(
          DebtDraft(
            lenderName: ' Ravi ',
            amountMinor: amountMinor,
            borrowedOn: CalendarDate(2026, 1, 5),
            dueDate: due,
            memberId: memberId,
          ),
          currencyCode: 'INR',
          receivedInAccountId: accountId,
          alreadyPaidMinor: paid,
        )
        .value;

    Future<Debt> pay(String id, int amountMinor, {String? accountId}) => db
        .debts
        .addPayment(
          debtId: id,
          amountMinor: amountMinor,
          date: january,
          accountId: accountId,
        )
        .value;

    test('payments lower what is pending until it is paid back', () async {
      var debt = await borrow(paid: 10000);
      expect((debt.lenderName, debt.remainingMinor), ('Ravi', 40000));

      debt = await pay(debt.id, 15000);
      expect((debt.paidMinor, debt.remainingMinor), (25000, 25000));
      expect(debt.progress, 0.5);

      final failure = await db.debts
          .addPayment(debtId: debt.id, amountMinor: 25001, date: january)
          .failure;
      expect(failure.message, 'This is more than what is left to pay.');

      debt = await pay(debt.id, 25000);
      expect(debt.isPaid, isTrue);
      expect(await db.debts.getDebts(unpaidOnly: true).value, isEmpty);
      expect(await db.debts.getPayments(debt.id).value, hasLength(3));
      // Nothing came from an account.
      expect(await db.balance(bank), 100000);
    });

    test('accounts change, but income and expenses do not', () async {
      final debt = await borrow(accountId: bank);
      expect(await db.balance(bank), 150000);
      await pay(debt.id, 20000, accountId: bank);
      expect(await db.balance(bank), 130000);

      final month = await totals();
      expect((month.incomeMinor, month.expenseMinor), (0, 0));
      final summary = await db.accounts.getSummary(bank).value;
      expect((summary.borrowedMinor, summary.repaidMinor), (50000, 20000));
      expect((summary.transferInMinor, summary.transferOutMinor), (0, 0));
      expect(summary.balanceMinor, 130000);

      final entries = await db.transactions.getTransactions().value;
      expect(
        [
          for (final entry in entries)
            (
              entry.transaction.description,
              entry.transaction.signedAmountMinor,
            ),
        ],
        [('Paid back to Ravi', -20000), ('Borrowed from Ravi', 50000)],
      );
    });

    test('removing a payment gives the money back, from either side', () async {
      final debt = await borrow();
      await pay(debt.id, 10000, accountId: bank);
      await pay(debt.id, 5000, accountId: bank);
      expect(await db.balance(bank), 85000);

      final payments = await db.debts.getPayments(debt.id).value;
      expect(payments.first.accountName, 'Bank');
      final small = payments.firstWhere((item) => item.amountMinor == 5000);
      await db.debts.removePayment(small.id).value;
      expect(await db.balance(bank), 90000);

      final entry = (await db.transactions.getTransactions().value).single;
      await db.transactions.deleteTransaction(entry.transaction.id).value;
      expect(await db.balance(bank), 100000);
      expect((await db.debts.getDebt(debt.id).value).paidMinor, 0);
    });

    test('a debt transaction cannot become income or an expense', () async {
      final debt = await borrow(accountId: bank);
      final entry = (await db.transactions.getTransactions().value).single;
      expect(entry.transaction.debtId, debt.id);
      await db.transactions
          .updateTransaction(
            entry.transaction.id,
            TransactionDraft(
              type: TransactionType.expense,
              accountId: bank,
              categoryId: DefaultCategoryIds.food,
              amountMinor: 1,
              description: 'Lunch',
              date: january,
            ),
          )
          .failure;
    });

    test('editing a debt also updates its transactions', () async {
      final mom = await addMember('Mom');
      final debt = await borrow(accountId: bank);
      await pay(debt.id, 20000, accountId: bank);

      DebtDraft draft(int amountMinor) => DebtDraft(
        lenderName: 'Asha',
        amountMinor: amountMinor,
        borrowedOn: CalendarDate(2026, 1, 4),
        memberId: mom.id,
      );
      await db.debts.updateDebt(debt.id, draft(19999)).failure;
      final updated = await db.debts.updateDebt(debt.id, draft(60000)).value;

      expect((updated.memberName, updated.remainingMinor), ('Mom', 40000));
      expect(await db.balance(bank), 140000);
      final entries = await db.transactions
          .getTransactions(filter: TransactionFilter(memberId: mom.id))
          .value;
      expect(
        [for (final entry in entries) entry.transaction.description],
        ['Paid back to Asha', 'Borrowed from Asha'],
      );
      expect(entries.last.transaction.date, CalendarDate(2026, 1, 4));
    });

    test('deleting a debt undoes everything', () async {
      final debt = await borrow(accountId: bank);
      await pay(debt.id, 20000, accountId: bank);
      await db.debts.deleteDebt(debt.id).value;

      expect(await db.balance(bank), 100000);
      expect(await db.transactions.getTransactions().value, isEmpty);
      expect(await db.count(Tables.debts), 0);
      expect(await db.count(Tables.debtPayments), 0);
    });

    test('a failed payment changes nothing', () async {
      final debt = await borrow();
      final dollars = await db.addAccount(name: 'US', currencyCode: 'USD');
      final failure = await db.debts
          .addPayment(
            debtId: debt.id,
            amountMinor: 100,
            date: january,
            accountId: dollars,
          )
          .failure;
      expect(failure.message, 'Choose an account in INR.');
      expect(await db.count(Tables.debtPayments), 0);
      expect(await db.count(Tables.transactions), 0);
    });

    test('debts follow a change of the currency', () async {
      final debt = await borrow();
      await db.accounts.changeCurrency(from: 'INR', to: 'USD').value;
      expect((await db.debts.getDebt(debt.id).value).currencyCode, 'USD');
    });

    test('the earliest due date comes first, paid ones last', () async {
      final none = await borrow();
      final late = await borrow(due: CalendarDate(2026, 3, 1));
      final soon = await borrow(due: CalendarDate(2026, 2, 1));
      final paid = await borrow(paid: 50000, due: CalendarDate(2026, 1, 6));
      expect(
        [for (final debt in await db.debts.getDebts().value) debt.id],
        [soon.id, late.id, none.id, paid.id],
      );
    });

    test('the phone reminds until it is paid back', () async {
      final phone = FakeNotifications();
      final reminders = PaymentReminderService(
        db.schedules,
        db.settings,
        phone,
        RedactingLogger(Talker()),
        db.debts,
        now: () => DateTime(2026, 1, 10, 12),
      );
      final debt = await borrow(due: CalendarDate(2026, 1, 20));
      await reminders.sync();
      final reminder = phone.scheduled.values.single;
      expect(reminder.title, 'Pay back Ravi tomorrow');
      expect(reminder.at.day, 19);
      expect(reminder.payload, '/debts/${debt.id}');

      await pay(debt.id, 50000);
      await reminders.sync();
      expect(phone.scheduled, isEmpty);
    });
  });
}
