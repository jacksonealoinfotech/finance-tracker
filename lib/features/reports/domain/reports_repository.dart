import 'dart:typed_data';

import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_date_format.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/reports/domain/financial_report.dart';

enum ReportFormat {
  /// Totals, categories and every transaction, for reading and printing.
  pdf,

  /// One row for each transaction, transfers included.
  transactionsCsv,

  /// One row for each category.
  categoriesCsv,
}

typedef ReportFile = ({String name, String mimeType, Uint8List bytes});

abstract interface class ReportsRepository {
  /// Emits after every saved change.
  Stream<void> get changes;

  /// Uses [currencyCode], or else [preferredCurrency] if it has transactions,
  /// or else a currency that does.
  Future<Result<FinancialReport>> getReport({
    required ReportPeriod period,
    required CalendarDate today,
    required String preferredCurrency,
    String? currencyCode,
  });

  /// Creates a file for the period and currency of [report]. CSV files always
  /// have `YYYY-MM-DD` dates, which every spreadsheet understands.
  Future<Result<ReportFile>> createFile(
    FinancialReport report,
    ReportFormat format, {
    AppDateFormat dateFormat,
  });
}
