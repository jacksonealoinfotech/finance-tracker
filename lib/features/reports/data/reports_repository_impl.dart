import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_date_format.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/insights/data/datasources/insights_local_data_source.dart';
import 'package:finanace_tracker/features/reports/data/report_csv.dart';
import 'package:finanace_tracker/features/reports/data/report_pdf.dart';
import 'package:finanace_tracker/features/reports/domain/financial_report.dart';
import 'package:finanace_tracker/features/reports/domain/reports_repository.dart';
import 'package:finanace_tracker/features/transactions/data/datasources/transaction_local_data_source.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ReportsRepository)
class ReportsRepositoryImpl implements ReportsRepository {
  ReportsRepositoryImpl(this._database, this._insights, this._transactions);

  final AppDatabase _database;
  final InsightsLocalDataSource _insights;
  final TransactionLocalDataSource _transactions;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<FinancialReport>> getReport({
    required ReportPeriod period,
    required CalendarDate today,
    required String preferredCurrency,
    String? currencyCode,
  }) => databaseCall(() async {
    final db = await _database.connection;
    final firstDays = await _insights.firstDays(db);
    final currency =
        currencyCode ??
        (firstDays.isEmpty || firstDays.containsKey(preferredCurrency)
            ? preferredCurrency
            : firstDays.keys.first);

    return FinancialReport(
      period: period,
      today: today,
      currencyCode: currency,
      currencies: firstDays.keys.toList(),
      firstDay: firstDays[currency],
      records: await _insights.dailyRecords(
        db,
        from: period.first,
        to: period.last,
        currencyCode: currency,
      ),
    );
  });

  @override
  Future<Result<ReportFile>> createFile(
    FinancialReport report,
    ReportFormat format, {
    AppDateFormat dateFormat = AppDateFormat.monthFirst,
  }) => databaseCall(() async {
    final suffix = '${report.period.code}-${report.currencyCode}';
    switch (format) {
      case ReportFormat.pdf:
        // Laying out many pages takes a while, so it must not block the app.
        final bytes = await compute(buildReportPdf, (
          report: report,
          dateFormat: dateFormat,
          entries: await _entries(report),
          regularFont: await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
          boldFont: await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
        ));
        return (
          name: 'report-$suffix.pdf',
          mimeType: 'application/pdf',
          bytes: bytes,
        );
      case ReportFormat.transactionsCsv:
        return (
          name: 'transactions-$suffix.csv',
          mimeType: 'text/csv',
          bytes: ReportCsv.transactions(await _entries(report)),
        );
      case ReportFormat.categoriesCsv:
        return (
          name: 'categories-$suffix.csv',
          mimeType: 'text/csv',
          bytes: ReportCsv.categories(report),
        );
    }
  });

  /// Every transaction of the report's period and currency, oldest first.
  Future<List<TransactionEntry>> _entries(FinancialReport report) async {
    final entries = await _transactions.search(
      await _database.connection,
      TransactionFilter(from: report.period.first, to: report.period.last),
      const PageRequest(limit: 1000000),
    );
    return [
      for (final entry in entries.reversed)
        if (entry.currencyCode == report.currencyCode) entry,
    ];
  }
}
