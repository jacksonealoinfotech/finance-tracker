import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../core/database/test_database.dart' show ResultExpectations;
import 'app_launcher.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  CategoryRepository categories() => getIt<CategoryRepository>();

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
    await tester.ensureVisible(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  Future<void> waitForMessage(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  Future<void> openCategories(WidgetTester tester) async {
    await tapText(tester, 'Settings');
    await tapText(tester, 'Categories');
  }

  testWidgets('create one with its own icon and colour, then edit it', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile);
    await openCategories(tester);
    await tapText(tester, 'Income');
    await tapText(tester, 'Category');

    // Starts with the type of the list.
    await tester.enterText(field('Category name'), 'salary');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(
      find.text('You already have a category named Salary.'),
      findsOneWidget,
    );
    await waitForMessage(tester);

    await tester.enterText(field('Category name'), 'Tutoring');
    await tester.pumpAndSettle();
    await tapTooltip(tester, 'Green');
    await tapTooltip(tester, 'education');
    await tapText(tester, 'Save');
    expect(find.text('Added by you'), findsOneWidget);

    final saved = (await categories().getCategories().value).singleWhere(
      (item) => item.name == 'Tutoring',
    );
    expect(saved.type, CategoryType.income);
    expect(saved.color, '#2E7D32');
    expect(saved.icon, 'education');

    await waitForMessage(tester);
    await tapText(tester, 'Tutoring');
    expect(find.text('Income category'), findsOneWidget);
    await tester.enterText(field('Category name'), 'Lessons');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(find.text('Lessons'), findsOneWidget);
    expect(find.text('Tutoring'), findsNothing);
  });

  testWidgets('a default category can be hidden but not deleted', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile);
    await openCategories(tester);
    await tapText(tester, 'Education');
    await tapTooltip(tester, 'More');
    expect(find.text('Delete category'), findsNothing);
    await tapText(tester, 'Hide category');
    expect(
      find.text('Expense category • came with the app • hidden'),
      findsOneWidget,
    );
    final hidden = await categories()
        .getCategory(DefaultCategoryIds.education)
        .value;
    expect(hidden.isActive, isFalse);

    await waitForMessage(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText(tester, 'Hidden categories');
  });

  testWidgets('deleting a used one moves its transactions', (tester) async {
    late String transactionId;
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        final account = await getIt<AccountRepository>()
            .createAccount(
              const AccountDraft(name: 'Bank', type: AccountType.bank),
            )
            .value;
        final category = await categories()
            .createCategory(
              const CategoryDraft(
                name: 'Aquarium',
                type: CategoryType.expense,
                icon: 'pets',
                color: '#1565C0',
              ),
            )
            .value;
        final transaction = await getIt<TransactionRepository>()
            .createTransaction(
              TransactionDraft(
                type: TransactionType.expense,
                accountId: account.id,
                categoryId: category.id,
                amountMinor: 5000,
                description: 'Fish food',
                date: CalendarDate.today(),
              ),
            )
            .value;
        transactionId = transaction.id;
      },
    );
    await openCategories(tester);
    await tapText(tester, 'Aquarium');
    await tapTooltip(tester, 'More');
    await tapText(tester, 'Delete category');
    expect(find.textContaining('used by 1 transaction.'), findsOneWidget);
    await tapText(tester, 'Move and delete');
    expect(find.text('Please choose one'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();
    await tapText(tester, 'Move and delete');

    expect(find.text('Aquarium'), findsNothing);
    final entry = await getIt<TransactionRepository>()
        .getTransaction(transactionId)
        .value;
    expect(entry.categoryName, 'Food');
  });

  testWidgets('add a category while adding a transaction', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () => getIt<AccountRepository>()
          .createAccount(
            const AccountDraft(name: 'Bank', type: AccountType.bank),
          )
          .value,
    );
    await tapText(tester, 'Add');
    await tester.enterText(field('Title'), 'Fish food');
    await tester.pumpAndSettle();
    await tapText(tester, 'Add category');
    await tester.enterText(field('Category name'), 'Aquarium');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');

    // What was typed before is still there.
    expect(find.text('Fish food'), findsOneWidget);
    final dropdown = find.widgetWithText(
      DropdownButtonFormField<String>,
      'Category',
    );
    await tester.ensureVisible(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    expect(find.text('Aquarium'), findsWidgets);
  });
}
