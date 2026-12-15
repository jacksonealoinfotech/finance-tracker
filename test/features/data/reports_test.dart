import 'dart:convert';
import 'dart:io';

import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/insights/data/datasources/insights_local_data_source.dart';
import 'package:finanace_tracker/features/reports/data/reports_repository_impl.dart';
import 'package:finanace_tracker/features/reports/domain/financial_report.dart';
import 'package:finanace_tracker/features/reports/domain/reports_repository.dart';
import 'package:finanace_tracker/features/transactions/data/datasources/transaction_local_data_source.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/database/test_database.dart';

void main() {
  // Loads the fonts from the assets.
  TestWidgetsFlutterBinding.ensureInitialized();

  late TestDatabase db;
  late ReportsRepositoryImpl reports;
  late String bank;
  final today = CalendarDate(2026, 3, 15);

  setUp(() async {
    db = TestDatabase();
    reports = ReportsRepositoryImpl(
      db.database,
      const InsightsLocalDataSource(),
      const TransactionLocalDataSource(),
    );
    bank = await db.addAccount();
  });

  Future<void> add(
    String date,
    int amountMinor, {
    String categoryId = DefaultCategoryIds.food,
    String? accountId,
    String description = 'Entry',
    String? notes,
  }) {
    final isIncome = categoryId == DefaultCategoryIds.salary;
    return db.transactions
        .createTransaction(
          TransactionDraft(
            type: isIncome ? TransactionType.income : TransactionType.expense,
            accountId: accountId ?? bank,
            categoryId: categoryId,
            amountMinor: amountMinor,
            description: description,
            date: CalendarDate.parse(date),
            notes: notes,
          ),
        )
        .value;
  }

  Future<FinancialReport> report(
    ReportKind kind,
    CalendarDate date, {
    String? currency,
  }) => reports
      .getReport(
        period: ReportPeriod.containing(kind, date),
        today: today,
        preferredCurrency: 'INR',
        currencyCode: currency,
      )
      .value;

  Future<List<String>> csv(FinancialReport report, ReportFormat format) async {
    final file = await reports.createFile(report, format).value;
    expect(file.mimeType, 'text/csv');
    // The mark that tells Excel to read UTF-8.
    expect(file.bytes.take(3), [0xEF, 0xBB, 0xBF]);
    final text = utf8.decode(file.bytes);
    expect(text, endsWith('\r\n'));
    return text.trim().split('\r\n');
  }

  test('periods cover whole months and years', () {
    final february = ReportPeriod.containing(
      ReportKind.monthly,
      CalendarDate(2028, 2, 10),
    );
    expect('${february.first} ${february.last}', '2028-02-01 2028-02-29');
    expect(february.moved(-2).code, '2027-12');
    final year = ReportPeriod.containing(ReportKind.yearly, today);
    expect('${year.first} ${year.last}', '2026-01-01 2026-12-31');
    expect(year.moved(-1).code, '2025');
  });

  test('a month and a year add up their own transactions', () async {
    await add('2025-12-31', 999);
    await add('2026-01-01', 5000000, categoryId: DefaultCategoryIds.salary);
    await add('2026-01-31', 3000, categoryId: DefaultCategoryIds.rent);
    await add('2026-01-05', 1000);
    await add('2026-01-06', 500);
    await add('2026-03-01', 7000);

    final january = await report(ReportKind.monthly, CalendarDate(2026, 1, 9));
    expect(january.incomeMinor, 5000000);
    expect(january.expenseMinor, 4500);
    expect(january.savedMinor, 4995500);
    expect(january.months, isEmpty);
    expect((january.hasPrevious, january.hasNext), (true, true));
    expect(
      [
        for (final share in january.categories(TransactionType.expense))
          (share.name, share.amountMinor, share.count),
      ],
      [('Rent', 3000, 1), ('Food', 1500, 2)],
    );

    final year = await report(ReportKind.yearly, today);
    expect(year.expenseMinor, 11500);
    expect(
      [for (final month in year.months) (month.month.month, month.savedMinor)],
      [(1, 4995500), (3, -7000)],
    );
    expect((year.hasPrevious, year.hasNext), (true, false));
    final before = await report(ReportKind.yearly, CalendarDate(2025, 1, 1));
    expect((before.hasPrevious, before.hasNext), (false, true));
  });

  test('CSV has every transaction of the period and currency', () async {
    final cash = await db.addAccount(name: 'Cash, home');
    final dollars = await db.addAccount(name: 'US', currencyCode: 'USD');
    await add('2026-03-02', 125050, description: 'Dinner "Taj"', notes: 'a\nb');
    await add('2026-03-01', 100, description: '=1+1', notes: '@x');
    await add('2026-03-03', 200, accountId: dollars);
    await add('2026-02-28', 300);
    await add('2026-03-04', 400, description: 'चाय ☕');
    await db.transactions
        .createTransfer(
          TransferDraft(
            fromAccountId: bank,
            toAccountId: cash,
            amountMinor: 5000,
            date: CalendarDate(2026, 3, 5),
          ),
        )
        .value;

    final march = await report(ReportKind.monthly, today);
    expect(await csv(march, ReportFormat.transactionsCsv), [
      'Date,Type,Title,Category,Account,To account,Amount,Currency,Note,Member',
      "2026-03-01,Expense,'=1+1,Food,Bank,,1.00,INR,'@x,",
      '2026-03-02,Expense,"Dinner ""Taj""",Food,Bank,,1250.50,INR,"a\nb",',
      '2026-03-04,Expense,चाय ☕,Food,Bank,,4.00,INR,,',
      '2026-03-05,Transfer,Transfer,,Bank,"Cash, home",50.00,INR,,',
    ]);
    final file = await reports
        .createFile(march, ReportFormat.transactionsCsv)
        .value;
    expect(file.name, 'transactions-2026-03-INR.csv');

    final inDollars = await report(ReportKind.monthly, today, currency: 'USD');
    expect(await csv(inDollars, ReportFormat.transactionsCsv), hasLength(2));
  });

  test('the category CSV has totals and shares', () async {
    await add('2026-03-01', 7500);
    await add('2026-03-02', 2500, categoryId: DefaultCategoryIds.rent);
    await add('2026-03-02', 100, categoryId: DefaultCategoryIds.salary);
    expect(
      await csv(
        await report(ReportKind.monthly, today),
        ReportFormat.categoriesCsv,
      ),
      [
        'Type,Category,Transactions,Amount,Currency,Percent',
        'Expense,Food,1,75.00,INR,75.0',
        'Expense,Rent,1,25.00,INR,25.0',
        'Income,Salary,1,1.00,INR,100.0',
      ],
    );
  });

  test('the PDF holds a year with many transactions', () async {
    await add('2026-01-01', 8500000, categoryId: DefaultCategoryIds.salary);
    await add('2026-02-01', 2500000, categoryId: DefaultCategoryIds.rent);
    await (await db.database.connection).transaction((txn) async {
      for (var i = 0; i < 1500; i++) {
        await const TransactionLocalDataSource().insert(txn, {
          'account_id': bank,
          'category_id': DefaultCategoryIds.groceries,
          'type': 'expense',
          'amount_minor': 1000 + i,
          'description': i == 3 ? 'दूध and milk' : 'Groceries $i',
          'transaction_date': '${CalendarDate(2026, 1, 1 + i % 70)}',
        });
      }
    });
    final file = await reports
        .createFile(await report(ReportKind.yearly, today), ReportFormat.pdf)
        .value;
    expect(file.name, 'report-2026-INR.pdf');
    expect(ascii.decode(file.bytes.sublist(0, 5)), '%PDF-');
    // More pages than the PDF package allows by default.
    final text = latin1.decode(file.bytes);
    final pages = RegExp(r'/Type\s*/Page\b').allMatches(text).length;
    expect(pages, greaterThan(20));

    // For looking at the result: REPORT_PDF=/some/file.pdf flutter test ...
    if (Platform.environment['REPORT_PDF'] case final target?) {
      File(target).writeAsBytesSync(file.bytes);
    }
  });
}
