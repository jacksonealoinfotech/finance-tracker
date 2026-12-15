import 'dart:convert';
import 'dart:typed_data';

import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/features/reports/domain/financial_report.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';

/// Writes reports as CSV for Excel, Google Sheets and similar apps.
abstract final class ReportCsv {
  static Uint8List transactions(List<TransactionEntry> entries) => _encode([
    [
      'Date',
      'Type',
      'Title',
      'Category',
      'Account',
      'To account',
      'Amount',
      'Currency',
      'Note',
      'Member',
    ],
    for (final entry in entries)
      [
        '${entry.transaction.date}',
        _typeName(entry.transaction.type),
        _text(entry.transaction.description),
        _text(entry.categoryName),
        _text(entry.accountName),
        _text(entry.toAccountName),
        MoneyParser.format(entry.transaction.amountMinor),
        entry.currencyCode,
        _text(entry.transaction.notes),
        _text(entry.memberName),
      ],
  ]);

  static Uint8List categories(FinancialReport report) => _encode([
    ['Type', 'Category', 'Transactions', 'Amount', 'Currency', 'Percent'],
    for (final (type, total) in [
      (TransactionType.expense, report.expenseMinor),
      (TransactionType.income, report.incomeMinor),
    ])
      for (final share in report.categories(type))
        [
          _typeName(type),
          _text(share.name),
          '${share.count}',
          MoneyParser.format(share.amountMinor),
          report.currencyCode,
          (share.amountMinor * 100 / total).toStringAsFixed(1),
        ],
  ]);

  static String _typeName(TransactionType type) => switch (type) {
    TransactionType.income => 'Income',
    TransactionType.expense => 'Expense',
    TransactionType.transfer => 'Transfer',
    TransactionType.debt => 'Debt',
  };

  /// Text that the user typed. A spreadsheet would run text that starts like a
  /// formula, so an apostrophe marks it as text.
  static String _text(String? text) {
    if (text == null) return '';
    return text.startsWith(RegExp(r'[=+\-@\t\r]')) ? "'$text" : text;
  }

  static Uint8List _encode(List<List<String>> rows) {
    final csv = rows.map((row) => '${row.map(_quote).join(',')}\r\n').join();
    // Excel needs the byte order mark to read UTF-8.
    return utf8.encode('﻿$csv');
  }

  static String _quote(String value) => value.contains(RegExp('[",\r\n]'))
      ? '"${value.replaceAll('"', '""')}"'
      : value;
}
