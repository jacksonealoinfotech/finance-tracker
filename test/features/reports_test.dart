import 'dart:convert';
import 'dart:typed_data';

import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/services/files/file_share_service.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../core/database/test_database.dart' show ResultExpectations;
import 'app_launcher.dart';

class _FakeShare implements FileShareService {
  final List<({String name, Uint8List bytes, Rect? origin})> files = [];
  bool isBroken = false;

  @override
  Future<void> share({
    required String name,
    required String mimeType,
    required Uint8List bytes,
    Rect? origin,
  }) async {
    if (isBroken) throw Exception('No app can open this');
    files.add((name: name, bytes: bytes, origin: origin));
  }
}

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  final today = CalendarDate.today();
  final lastMonth = CalendarDate(today.year, today.month - 1, 1);
  final lastMonthName = Formatters.formatMonth(lastMonth.toDateTime());
  late _FakeShare share;

  Future<void> openReports(WidgetTester tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        share = _FakeShare();
        getIt
          ..unregister<FileShareService>()
          ..registerSingleton<FileShareService>(share);
        final account = await getIt<AccountRepository>()
            .createAccount(
              const AccountDraft(name: 'Bank', type: AccountType.bank),
            )
            .value;
        for (final (type, category, amount, date) in [
          (
            TransactionType.income,
            DefaultCategoryIds.salary,
            100000,
            CalendarDate(today.year, today.month, 1),
          ),
          (
            TransactionType.expense,
            DefaultCategoryIds.food,
            40000,
            CalendarDate(today.year, today.month, 1),
          ),
          (TransactionType.expense, DefaultCategoryIds.rent, 70000, lastMonth),
        ]) {
          await getIt<TransactionRepository>()
              .createTransaction(
                TransactionDraft(
                  type: type,
                  accountId: account.id,
                  categoryId: category,
                  amountMinor: amount,
                  description: 'Entry',
                  date: date,
                ),
              )
              .value;
        }
      },
    );
    GoRouter.of(MessengerService.rootNavigatorKey.currentContext!)
        .push<void>('/reports')
        .ignore();
    await tester.pumpAndSettle();
  }

  testWidgets('steps through months, years and categories', (tester) async {
    await openReports(tester);
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('₹600.00'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text(lastMonthName), findsOneWidget);
    expect(find.text('Overspent'), findsOneWidget);
    expect(find.text('₹700.00'), findsNWidgets(2));
    await tester.scrollUntilVisible(
      find.text('Expenses by category'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Rent'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
    await tester.pumpAndSettle();

    await tapText(tester, 'Yearly');
    expect(find.text('${lastMonth.year}'), findsOneWidget);
    await tapText(tester, lastMonthName);
    await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Previous month'), findsOneWidget);
    expect(find.text(lastMonthName), findsOneWidget);
  });

  testWidgets('exports the report on screen', (tester) async {
    await openReports(tester);
    await tapText(tester, 'Transactions as CSV');
    await tapText(tester, 'Category summary as CSV');
    final month = '$today'.substring(0, 7);
    expect(
      [for (final file in share.files) file.name],
      ['transactions-$month-INR.csv', 'categories-$month-INR.csv'],
    );
    expect(
      utf8.decode(share.files.first.bytes),
      allOf(contains('Salary'), contains('Food'), isNot(contains('Rent'))),
    );
    expect(share.files.first.origin!.isEmpty, isFalse);
    expect(find.text('Creating the file…'), findsNothing);

    share.isBroken = true;
    await tapText(tester, 'Transactions as CSV');
    expect(find.byType(SnackBar), findsOneWidget);
    expect(share.files, hasLength(2));
  });

  testWidgets('a period without records offers no export', (tester) async {
    await launch(tester, savedProfile: savedProfile);
    GoRouter.of(MessengerService.rootNavigatorKey.currentContext!)
        .push<void>('/reports')
        .ignore();
    await tester.pumpAndSettle();
    expect(find.text('Nothing to report'), findsOneWidget);
    expect(find.text('PDF report'), findsNothing);
  });
}
