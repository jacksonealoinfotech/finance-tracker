import 'dart:typed_data';

import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/app_date_format.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:finanace_tracker/features/reports/domain/financial_report.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart';

/// Everything for one PDF, so that it can be sent to another isolate.
typedef ReportPdfInput = ({
  FinancialReport report,
  AppDateFormat dateFormat,
  List<TransactionEntry> entries,
  ByteData regularFont,
  ByteData boldFont,
});

/// Lays out a report on A4 pages.
Future<Uint8List> buildReportPdf(ReportPdfInput input) {
  final (:report, :dateFormat, :entries, :regularFont, :boldFont) = input;
  final currency = AppCurrency.fromCode(report.currencyCode);
  String money(int amount) =>
      Formatters.formatCurrency(amount, currency: currency);

  final period = report.period;
  final periodName = period.isMonthly
      ? Formatters.formatMonth(period.first.toDateTime())
      : '${period.first.year}';

  List<Widget> shareTable(
    String title,
    String heading,
    List<AmountShare> shares,
    int total,
  ) {
    if (shares.isEmpty) return const [];
    return _section(
      title,
      [heading, 'Transactions', 'Share', 'Amount'],
      [
        for (final AmountShare(:name, :count, :amountMinor) in shares)
          [
            name,
            '$count',
            '${(amountMinor * 100 / total).toStringAsFixed(1)}%',
            money(amountMinor),
          ],
      ],
      widths: const [4, 2, 2, 3],
      rightAligned: const {1, 2, 3},
    );
  }

  final document = Document(
    title: 'Financial report $periodName',
    theme: ThemeData.withFont(
      base: Font.ttf(regularFont),
      bold: Font.ttf(boldFont),
    ),
  );
  document.addPage(
    MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const EdgeInsets.all(36),
      // The default of 20 is too low for a year of transactions.
      maxPages: 10000,
      footer: (context) => Align(
        alignment: Alignment.centerRight,
        child: Text(
          'Page ${context.pageNumber} of ${context.pagesCount}',
          style: const TextStyle(fontSize: 8, color: PdfColors.grey700),
        ),
      ),
      build: (_) => [
        Text(
          'Financial report',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        Text(
          '$periodName • ${report.currencyCode} • Created '
          '${Formatters.formatDate(report.today.toDateTime(), format: dateFormat)}',
          style: const TextStyle(color: PdfColors.grey700),
        ),
        ..._section(
          'Summary',
          const ['Income', 'Expenses', 'Saved'],
          [
            [
              money(report.incomeMinor),
              money(report.expenseMinor),
              money(report.savedMinor),
            ],
          ],
          widths: const [1, 1, 1],
        ),
        if (!period.isMonthly)
          ..._section(
            'By month',
            const ['Month', 'Income', 'Expenses', 'Saved'],
            [
              for (final month in report.months)
                [
                  Formatters.formatMonth(month.month.toDateTime()),
                  money(month.incomeMinor),
                  money(month.expenseMinor),
                  money(month.savedMinor),
                ],
            ],
            widths: const [3, 3, 3, 3],
            rightAligned: const {1, 2, 3},
          ),
        ...shareTable(
          'Expenses by category',
          'Category',
          report.categories(TransactionType.expense),
          report.expenseMinor,
        ),
        ...shareTable(
          'Income by category',
          'Category',
          report.categories(TransactionType.income),
          report.incomeMinor,
        ),
        ...shareTable(
          'Expenses by family member',
          'Member',
          report.members(TransactionType.expense),
          report.expenseMinor,
        ),
        ...shareTable(
          'Income by family member',
          'Member',
          report.members(TransactionType.income),
          report.incomeMinor,
        ),
        ..._section(
          'Transactions',
          const ['Date', 'Title', 'Category', 'Account', 'Amount'],
          [
            for (final entry in entries)
              [
                Formatters.formatDate(
                  entry.transaction.date.toDateTime(),
                  format: dateFormat,
                ),
                [
                  entry.transaction.description,
                  if (entry.memberName case final name?) '($name)',
                ].join(' '),
                entry.categoryName ??
                    (entry.transaction.type == TransactionType.debt
                        ? 'Debt'
                        : 'Transfer'),
                if (entry.toAccountName case final to?)
                  '${entry.accountName} to $to'
                else
                  entry.accountName,
                switch (entry.transaction.type) {
                  TransactionType.income =>
                    '+${money(entry.transaction.amountMinor)}',
                  TransactionType.expense =>
                    '-${money(entry.transaction.amountMinor)}',
                  TransactionType.transfer => money(
                    entry.transaction.amountMinor,
                  ),
                  TransactionType.debt =>
                    '${entry.transaction.signedAmountMinor < 0 ? '-' : '+'}'
                        '${money(entry.transaction.amountMinor)}',
                },
              ],
          ],
          widths: const [2.2, 3.5, 2.5, 2.5, 2.6],
          rightAligned: const {4},
        ),
      ],
    ),
  );
  return document.save();
}

List<Widget> _section(
  String title,
  List<String> headers,
  List<List<String>> rows, {
  required List<double> widths,
  Set<int> rightAligned = const {},
}) {
  final alignments = {
    for (var column = 0; column < headers.length; column++)
      column: rightAligned.contains(column)
          ? Alignment.centerRight
          : Alignment.centerLeft,
  };
  return [
    SizedBox(height: 18),
    Text(
      title,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
    ),
    SizedBox(height: 6),
    TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      border: const TableBorder(
        horizontalInside: BorderSide(color: PdfColors.grey300, width: 0.5),
        bottom: BorderSide(color: PdfColors.grey300, width: 0.5),
      ),
      headerStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
      headerDecoration: const BoxDecoration(color: PdfColors.grey200),
      cellStyle: const TextStyle(fontSize: 9),
      headerAlignments: alignments,
      cellAlignments: alignments,
      columnWidths: {
        for (final (column, width) in widths.indexed)
          column: FlexColumnWidth(width),
      },
    ),
  ];
}
