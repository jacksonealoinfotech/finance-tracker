import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/error/failure.dart';
import 'package:finanace_tracker/core/usecases/usecase.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/usecases/get_account_balances.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/goals/domain/entities/savings_goal.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/services/transfer_preview.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/database/test_database.dart';

void main() {
  late TestDatabase db;
  final january = CalendarDate(2026, 1, 10);

  setUp(() => db = TestDatabase());

  TransactionDraft expense(
    String accountId, {
    int amountMinor = 10000,
    String description = 'Lunch',
    CalendarDate? date,
    String categoryId = DefaultCategoryIds.food,
  }) => TransactionDraft(
    type: TransactionType.expense,
    accountId: accountId,
    categoryId: categoryId,
    amountMinor: amountMinor,
    description: description,
    date: date ?? january,
  );

  TransactionDraft income(String accountId, int amountMinor) =>
      TransactionDraft(
        type: TransactionType.income,
        accountId: accountId,
        categoryId: DefaultCategoryIds.freelance,
        amountMinor: amountMinor,
        description: 'Website',
        date: january,
      );

  group('accounts', () {
    const draft = AccountDraft(
      name: ' HDFC ',
      type: AccountType.creditCard,
      institutionName: 'HDFC Bank',
      lastFourDigits: '1234',
      openingBalanceMinor: -50000,
    );

    test('create, read, update and delete', () async {
      final created = await db.accounts.createAccount(draft).value;
      expect(created.name, 'HDFC');
      expect(created.type, AccountType.creditCard);
      expect(created.openingBalanceMinor, -50000);
      expect(created.createdAt.isUtc, isTrue);
      expect(await db.accounts.getAccount(created.id).value, created);

      final updated = await db.accounts
          .updateAccount(
            created.id,
            const AccountDraft(name: 'Wallet', type: AccountType.cash),
          )
          .value;
      expect(updated.name, 'Wallet');
      expect(updated.lastFourDigits, isNull);

      await db.accounts.deleteAccount(created.id).value;
      expect(
        await db.accounts.getAccount(created.id).failure,
        isA<NotFoundFailure>(),
      );
    });

    test('an inactive account is hidden, not lost', () async {
      final id = await db.addAccount();
      await db.accounts.setAccountActive(id, isActive: false).value;
      expect(await db.accounts.getAccounts().value, isEmpty);
      expect(
        await db.accounts.getAccounts(includeInactive: true).value,
        hasLength(1),
      );
    });

    test('an account in use cannot be deleted or change currency', () async {
      final id = await db.addAccount();
      await db.transactions.createTransaction(expense(id)).value;

      expect(
        await db.accounts.deleteAccount(id).failure,
        isA<ValidationFailure>(),
      );
      expect(
        await db.accounts
            .updateAccount(
              id,
              const AccountDraft(
                name: 'Bank',
                type: AccountType.bank,
                currencyCode: 'USD',
              ),
            )
            .failure,
        isA<ValidationFailure>(),
      );
    });

    test('rejects invalid values', () async {
      for (final invalid in const [
        AccountDraft(name: '  ', type: AccountType.cash),
        AccountDraft(name: 'A', type: AccountType.cash, lastFourDigits: '12'),
        AccountDraft(name: 'A', type: AccountType.cash, currencyCode: 'rs'),
      ]) {
        final failure = await db.accounts.createAccount(invalid).failure;
        expect(failure, isA<ValidationFailure>());
        expect(failure.code, DatabaseErrorCodes.invalidValue);
      }
    });
  });

  group('categories', () {
    CategoryDraft category(
      String name, {
      CategoryType type = CategoryType.expense,
      String? parentId,
    }) => CategoryDraft(
      name: name,
      type: type,
      icon: 'food',
      color: '#aabbcc',
      parentId: parentId,
    );

    test('refuses a duplicate name, ignoring case', () async {
      final failure = await db.categories
          .createCategory(category('GROCERIES'))
          .failure;
      expect(failure.code, DatabaseErrorCodes.duplicate);

      // The same name is fine for the other type.
      await db.categories
          .createCategory(category('Groceries', type: CategoryType.income))
          .value;
    });

    test('default ones can be changed and hidden, not deleted', () async {
      const id = DefaultCategoryIds.food;
      final updated = await db.categories
          .updateCategory(id, category('Meals'))
          .value;
      expect(updated.name, 'Meals');
      expect(updated.color, '#AABBCC');
      expect(updated.isDefault, isTrue);

      await db.categories.setCategoryActive(id, isActive: false).value;
      final visible = await db.categories
          .getCategories(type: CategoryType.expense)
          .value;
      expect(visible, hasLength(17));
      expect(
        await db.categories.deleteCategory(id).failure,
        isA<ValidationFailure>(),
      );
    });

    test(
      'names a hidden category in the way, and allows saving again',
      () async {
        const id = DefaultCategoryIds.groceries;
        await db.categories.setCategoryActive(id, isActive: false).value;
        final failure = await db.categories
            .createCategory(category(' groceries '))
            .failure;
        expect(failure.message, contains('hidden category named Groceries'));
        await db.categories.updateCategory(id, category('GROCERIES')).value;
      },
    );

    test('the type of a default one is fixed', () async {
      expect(
        await db.categories
            .updateCategory(DefaultCategoryIds.salary, category('Salary'))
            .failure,
        isA<ValidationFailure>(),
      );
    });

    test('deleting moves the records and removes the budget', () async {
      final bank = await db.addAccount();
      final pets = await db.categories.createCategory(category('Pets')).value;
      final saved = await db.transactions
          .createTransaction(expense(bank, categoryId: pets.id))
          .value;
      final removed = await db.transactions
          .createTransaction(expense(bank, categoryId: pets.id))
          .value;
      await db.transactions.deleteTransaction(removed.id).value;
      await db.budgets
          .createBudget(
            BudgetDraft(
              name: 'Pets',
              amountMinor: 50000,
              period: BudgetPeriod.monthly,
              startDate: january,
              categoryId: pets.id,
            ),
          )
          .value;

      expect(
        await db.categories.getUsage(pets.id).value,
        const CategoryUsage(
          transactionCount: 1,
          scheduleCount: 0,
          budgetCount: 1,
        ),
      );
      for (final target in [null, pets.id, DefaultCategoryIds.salary]) {
        expect(
          await db.categories.deleteCategory(pets.id, moveToId: target).failure,
          isA<ValidationFailure>(),
        );
      }
      expect(await db.count(Tables.budgets), 1);

      await db.categories
          .deleteCategory(pets.id, moveToId: DefaultCategoryIds.food)
          .value;
      final entry = await db.transactions.getTransaction(saved.id).value;
      expect(entry.categoryName, 'Food');
      expect(await db.count(Tables.budgets), 0);
      expect(await db.balance(bank), -10000);
    });

    test('one that only a deleted transaction used can be deleted', () async {
      final bank = await db.addAccount();
      final pets = await db.categories.createCategory(category('Pets')).value;
      final removed = await db.transactions
          .createTransaction(expense(bank, categoryId: pets.id))
          .value;
      await db.transactions.deleteTransaction(removed.id).value;
      await db.categories.deleteCategory(pets.id).value;
      expect(
        await db.categories.getCategory(pets.id).failure,
        isA<NotFoundFailure>(),
      );
    });

    test('subcategories keep the type and never form a loop', () async {
      final parent = await db.categories.createCategory(category('Pets')).value;
      final child = await db.categories
          .createCategory(category('Vet', parentId: parent.id))
          .value;

      expect(
        await db.categories
            .updateCategory(parent.id, category('Pets', parentId: child.id))
            .failure,
        isA<ValidationFailure>(),
      );
      expect(
        await db.categories
            .createCategory(
              category('Sale', type: CategoryType.income, parentId: parent.id),
            )
            .failure,
        isA<ValidationFailure>(),
      );
      expect(
        await db.categories.deleteCategory(parent.id).failure,
        isA<ValidationFailure>(),
      );
      await db.categories.deleteCategory(child.id).value;
      await db.categories.deleteCategory(parent.id).value;
    });
  });

  group('transactions', () {
    test('create, read, update, and change the balance', () async {
      final id = await db.addAccount(openingBalanceMinor: 100000);
      await db.transactions.createTransaction(income(id, 125050)).value;
      final created = await db.transactions
          .createTransaction(expense(id, amountMinor: 1))
          .value;
      expect(created.signedAmountMinor, -1);
      expect(await db.balance(id), 225049);

      await db.transactions
          .updateTransaction(created.id, expense(id, amountMinor: 50))
          .value;
      expect(await db.balance(id), 225000);
    });

    test('large amounts and many small ones stay exact', () async {
      final id = await db.addAccount();
      // The first whole number that floating point cannot hold.
      const large = 9007199254740992 + 1;
      await db.transactions.createTransaction(income(id, large)).value;
      expect(await db.balance(id), large);
      for (var i = 0; i < 10; i++) {
        await db.transactions
            .createTransaction(expense(id, amountMinor: 10))
            .value;
      }
      expect(await db.balance(id), large - 100);
    });

    test('soft delete hides it but keeps the row', () async {
      final id = await db.addAccount();
      final created = await db.transactions
          .createTransaction(expense(id))
          .value;

      await db.transactions.deleteTransaction(created.id).value;

      expect(await db.balance(id), 0);
      expect(await db.transactions.getTransactions().value, isEmpty);
      expect(
        await db.transactions.getTransaction(created.id).failure,
        isA<NotFoundFailure>(),
      );
      expect(
        await db.transactions
            .updateTransaction(created.id, expense(id))
            .failure,
        isA<NotFoundFailure>(),
      );
      expect(
        await db.count(Tables.transactions, where: 'deleted_at IS NOT NULL'),
        1,
      );
    });

    test('filters, searches and pages, newest first', () async {
      final bank = await db.addAccount();
      final cash = await db.addAccount(name: 'Cash');
      for (var day = 1; day <= 5; day++) {
        await db.transactions
            .createTransaction(
              expense(
                bank,
                description: 'Tea $day',
                date: january.addDays(day),
              ),
            )
            .value;
      }
      await db.transactions
          .createTransaction(expense(cash, description: '50% off'))
          .value;
      await db.transactions.createTransaction(income(bank, 500)).value;

      Future<List<String>> find(
        TransactionFilter filter, [
        PageRequest page = const PageRequest(),
      ]) async {
        final found = await db.transactions
            .getTransactions(filter: filter, page: page)
            .value;
        return [for (final t in found) t.transaction.description];
      }

      expect(await find(TransactionFilter(accountId: cash)), ['50% off']);
      expect(
        await find(const TransactionFilter(type: TransactionType.income)),
        ['Website'],
      );
      expect(
        await find(
          TransactionFilter(from: january.addDays(2), to: january.addDays(3)),
        ),
        ['Tea 3', 'Tea 2'],
      );
      expect(await find(const TransactionFilter(searchText: 'tea')), [
        for (var day = 5; day >= 1; day--) 'Tea $day',
      ]);
      expect(await find(const TransactionFilter(searchText: '0%')), [
        '50% off',
      ]);
      expect(await find(const TransactionFilter(searchText: '_')), isEmpty);
      expect(await find(const TransactionFilter(searchText: 'freelan')), [
        'Website',
      ]);

      const page = PageRequest(limit: 2);
      final filter = TransactionFilter(from: january.addDays(1));
      expect(await find(filter, page), ['Tea 5', 'Tea 4']);
      expect(await find(filter, page.next), ['Tea 3', 'Tea 2']);
      expect(await find(filter, page.next.next), ['Tea 1']);
    });

    test('refuses a missing account and a category of another type', () async {
      final id = await db.addAccount();
      for (final draft in [
        expense('missing'),
        expense(id, categoryId: DefaultCategoryIds.salary),
      ]) {
        final failure = await db.transactions.createTransaction(draft).failure;
        expect(failure.code, DatabaseErrorCodes.linkedRecord);
      }
    });
  });

  group('transfers', () {
    late String bank;
    late String cash;

    setUp(() async {
      bank = await db.addAccount(openingBalanceMinor: 100000);
      cash = await db.addAccount(name: 'Cash');
    });

    TransferDraft transfer(String from, String to, {int amount = 30000}) =>
        TransferDraft(
          fromAccountId: from,
          toAccountId: to,
          amountMinor: amount,
          date: january,
        );

    Future<(int, int)> balances() async =>
        (await db.balance(bank), await db.balance(cash));

    test('move money without counting as income or expense', () async {
      final saved = await db.transactions
          .createTransfer(transfer(bank, cash))
          .value;

      expect(saved.outgoing.accountId, bank);
      expect(saved.incoming.accountId, cash);
      expect(await balances(), (70000, 30000));
      expect(
        await db.transactions
            .getTotals(from: january, to: january, currencyCode: 'INR')
            .value,
        const TransactionTotals(incomeMinor: 0, expenseMinor: 0),
      );
    });

    test('the account summary explains the balance', () async {
      await db.transactions.createTransfer(transfer(bank, cash)).value;
      await db.transactions
          .createTransfer(transfer(cash, bank, amount: 1000))
          .value;
      await db.transactions.createTransaction(income(bank, 500)).value;
      final deleted = await db.transactions
          .createTransaction(expense(bank))
          .value;
      await db.transactions.deleteTransaction(deleted.id).value;
      await db.transactions
          .createTransaction(expense(bank, amountMinor: 200))
          .value;

      final summary = await db.accounts.getSummary(bank).value;
      expect(summary.account.openingBalanceMinor, 100000);
      expect(summary.incomeMinor, 500);
      expect(summary.expenseMinor, 200);
      expect(summary.transferInMinor, 1000);
      expect(summary.transferOutMinor, 30000);
      expect(summary.balanceMinor, 71300);
      expect(summary.balanceMinor, await db.balance(bank));
      expect(summary.isInUse, isTrue);

      final unused = await db.addAccount(name: 'New');
      expect((await db.accounts.getSummary(unused).value).isInUse, isFalse);
    });

    test('can be changed and even reversed as a whole', () async {
      final saved = await db.transactions
          .createTransfer(transfer(bank, cash))
          .value;
      final reversed = await db.transactions
          .updateTransfer(saved.groupId, transfer(cash, bank, amount: 500))
          .value;

      expect(reversed.outgoing.id, saved.outgoing.id);
      expect(reversed.outgoing.createdAt, saved.outgoing.createdAt);
      expect(await balances(), (100500, -500));
      expect(
        await db.transactions
            .updateTransaction(saved.outgoing.id, expense(bank))
            .failure,
        isA<ValidationFailure>(),
      );
    });

    test('are one entry, found through either account or side', () async {
      final saved = await db.transactions
          .createTransfer(transfer(bank, cash))
          .value;

      for (final filter in [
        const TransactionFilter(),
        TransactionFilter(accountId: bank),
        TransactionFilter(accountId: cash),
        const TransactionFilter(searchText: 'cash'),
      ]) {
        final entry =
            (await db.transactions.getTransactions(filter: filter).value)
                .single;
        expect(entry.accountName, 'Bank');
        expect(entry.toAccountName, 'Cash');
      }
      final entry = await db.transactions
          .getTransaction(saved.incoming.id)
          .value;
      expect(entry.transaction, saved.outgoing);
    });

    test('deleting one side deletes both', () async {
      final saved = await db.transactions
          .createTransfer(transfer(bank, cash))
          .value;
      await db.transactions.deleteTransaction(saved.incoming.id).value;

      expect(await balances(), (100000, 0));
      expect(await db.transactions.getTransactions().value, isEmpty);
    });

    test('totals by currency, for all accounts or one', () async {
      final dollars = await db.addAccount(name: 'USD', currencyCode: 'USD');
      final savings = await db.addAccount(name: 'US 2', currencyCode: 'USD');
      await db.transactions.createTransfer(transfer(bank, cash)).value;
      await db.transactions
          .createTransfer(transfer(cash, bank, amount: 1000))
          .value;
      await db.transactions
          .createTransfer(transfer(dollars, savings, amount: 700))
          .value;
      final deleted = await db.transactions
          .createTransfer(transfer(bank, cash))
          .value;
      await db.transactions.deleteTransaction(deleted.outgoing.id).value;
      await db.transactions.createTransaction(income(bank, 500)).value;

      Future<List<TransferTotals>> totals(CalendarDate day, [String? id]) => db
          .transactions
          .getTransferTotals(from: day, to: day, accountId: id)
          .value;

      expect(await totals(january), const [
        TransferTotals(currencyCode: 'INR', inMinor: 31000, outMinor: 31000),
        TransferTotals(currencyCode: 'USD', inMinor: 700, outMinor: 700),
      ]);
      expect(await totals(january, bank), const [
        TransferTotals(currencyCode: 'INR', inMinor: 1000, outMinor: 30000),
      ]);
      expect(await totals(january.addDays(1)), isEmpty);
    });

    test('the preview matches the balances after saving', () async {
      final savings = await db.addAccount(name: 'Savings');
      final getBalances = GetAccountBalances(db.accounts);

      Future<List<BalanceChange>> preview(
        TransferDraft draft, {
        TransactionEntry? original,
      }) async => previewTransfer(
        balances: await getBalances(const NoParams()).value,
        fromAccountId: draft.fromAccountId,
        toAccountId: draft.toAccountId,
        amountMinor: draft.amountMinor,
        original: original,
      );

      Future<void> expectSaved(List<BalanceChange> changes) async {
        for (final change in changes) {
          expect(await db.balance(change.account.id), change.afterMinor);
        }
      }

      final first = transfer(bank, cash);
      final added = await preview(first);
      expect(added, hasLength(2));
      expect(added.any((change) => change.isOverdrawn), isFalse);
      final saved = await db.transactions.createTransfer(first).value;
      await expectSaved(added);

      final original = await db.transactions
          .getTransaction(saved.outgoing.id)
          .value;
      expect(await preview(first, original: original), isEmpty);

      // Other accounts: the cash account gives its money back too.
      for (final next in [
        transfer(bank, savings, amount: 200000),
        transfer(cash, bank, amount: 500),
      ]) {
        final current = await db.transactions
            .getTransaction(saved.outgoing.id)
            .value;
        final changes = await preview(next, original: current);
        expect(changes, hasLength(3));
        expect(changes.where((change) => change.isOverdrawn), hasLength(1));
        await db.transactions.updateTransfer(saved.groupId, next).value;
        await expectSaved(changes);
      }
    });

    test('an invalid transfer saves nothing', () async {
      final dollars = await db.addAccount(name: 'USD', currencyCode: 'USD');
      for (final invalid in [
        transfer(bank, bank),
        transfer(bank, dollars),
        transfer(bank, cash, amount: 0),
      ]) {
        expect(
          await db.transactions.createTransfer(invalid).failure,
          isA<ValidationFailure>(),
        );
      }
      expect(
        await db.transactions.createTransfer(transfer(bank, 'x')).failure,
        isA<NotFoundFailure>(),
      );
      expect(await db.count(Tables.transactions), 0);
    });
  });

  test('reports every saved change, and no failed one', () async {
    var changes = 0;
    final subscription = db.accounts.changes.listen((_) => changes++);
    addTearDown(subscription.cancel);

    final id = await db.addAccount();
    await db.accounts.setAccountActive(id, isActive: false).value;
    await db.transactions.createTransaction(expense('missing')).failure;
    await pumpEventQueue();
    expect(changes, 2);
  });

  test('totals add up one currency only', () async {
    final rupees = await db.addAccount();
    final dollars = await db.addAccount(name: 'USD', currencyCode: 'USD');
    await db.transactions.createTransaction(income(rupees, 700)).value;
    await db.transactions.createTransaction(income(dollars, 900)).value;
    await db.transactions
        .createTransaction(expense(rupees, amountMinor: 200))
        .value;

    final totals = await db.transactions
        .getTotals(from: january, to: january, currencyCode: 'INR')
        .value;
    expect(totals.netMinor, 500);
  });

  test('expenses by category match the total of the same period', () async {
    final rupees = await db.addAccount();
    final dollars = await db.addAccount(name: 'USD', currencyCode: 'USD');
    final deleted = await db.transactions
        .createTransaction(expense(rupees))
        .value;
    await db.transactions.deleteTransaction(deleted.id).value;
    for (final draft in [
      expense(rupees, amountMinor: 100),
      expense(rupees, amountMinor: 250),
      expense(rupees, amountMinor: 900, categoryId: DefaultCategoryIds.rent),
      expense(rupees, date: january.addDays(1)),
      expense(dollars),
      income(rupees, 5000),
    ]) {
      await db.transactions.createTransaction(draft).value;
    }

    final totals = await db.transactions
        .getExpensesByCategory(from: january, to: january, currencyCode: 'INR')
        .value;
    expect(
      [for (final total in totals) (total.name, total.amountMinor)],
      [('Rent', 900), ('Food', 350)],
    );
    final month = await db.transactions
        .getTotals(from: january, to: january, currencyCode: 'INR')
        .value;
    expect(month.expenseMinor, 1250);
  });

  test('income sources link to income only', () async {
    final accountId = await db.addAccount();
    final source = await db.incomeSources
        .createSource(
          IncomeSourceDraft(
            name: 'Acme website',
            type: IncomeSourceType.project,
            defaultAmountMinor: 2500000,
            accountId: accountId,
          ),
        )
        .value;
    expect(source.isRecurring, isFalse);

    TransactionDraft linked(TransactionType type, String categoryId) =>
        TransactionDraft(
          type: type,
          accountId: accountId,
          categoryId: categoryId,
          amountMinor: 100,
          description: 'x',
          date: january,
          incomeSourceId: source.id,
        );
    await db.transactions
        .createTransaction(
          linked(TransactionType.income, DefaultCategoryIds.projectIncome),
        )
        .value;
    expect(
      await db.transactions
          .createTransaction(
            linked(TransactionType.expense, DefaultCategoryIds.food),
          )
          .failure,
      isA<ValidationFailure>(),
    );
    expect(
      await db.incomeSources.deleteSource(source.id).failure,
      isA<ValidationFailure>(),
    );
    await db.incomeSources.setSourceActive(source.id, isActive: false).value;
    expect(await db.incomeSources.getSources().value, isEmpty);
  });

  test('budgets need an expense category or none', () async {
    BudgetDraft budget(String? categoryId, {CalendarDate? end}) => BudgetDraft(
      name: 'Food',
      amountMinor: 500000,
      period: BudgetPeriod.monthly,
      startDate: january,
      endDate: end,
      categoryId: categoryId,
    );

    final created = await db.budgets
        .createBudget(budget(DefaultCategoryIds.food))
        .value;
    await db.budgets.updateBudget(created.id, budget(null)).value;
    for (final invalid in [
      budget(DefaultCategoryIds.salary),
      budget(null, end: january.addDays(-1)),
    ]) {
      expect(
        await db.budgets.createBudget(invalid).failure,
        isA<ValidationFailure>(),
      );
    }
    await db.budgets.deleteBudget(created.id).value;
    expect(await db.budgets.getBudgets().value, isEmpty);
  });

  test('a savings goal always equals its contributions', () async {
    final goal = await db.goals
        .createGoal(
          const SavingsGoalDraft(name: 'Laptop', targetAmountMinor: 8000000),
        )
        .value;

    Future<SavingsGoal> add(int amount) => db.goals
        .addContribution(goalId: goal.id, amountMinor: amount, date: january)
        .value;
    await add(100000);
    expect((await add(50050)).currentAmountMinor, 150050);

    final contributions = await db.goals.getContributions(goal.id).value;
    final first = contributions.firstWhere((c) => c.amountMinor == 100000);
    final after = await db.goals.removeContribution(first.id).value;
    expect(after.currentAmountMinor, 50050);

    expect(
      await db.goals.deleteGoal(goal.id).failure,
      isA<ValidationFailure>(),
    );
    await db.goals.setGoalStatus(goal.id, SavingsGoalStatus.cancelled).value;
    expect(
      await db.goals
          .addContribution(goalId: goal.id, amountMinor: 1, date: january)
          .failure,
      isA<ValidationFailure>(),
    );
  });

  test('settings are saved once per key', () async {
    expect(await db.settings.getSetting('theme').value, isNull);
    await db.settings.saveSetting('theme', 'dark').value;
    await db.settings.saveSetting('theme', 'light').value;
    expect(await db.settings.getSettings().value, {'theme': 'light'});
    await db.settings.removeSetting('theme').value;
    expect(await db.settings.getSettings().value, isEmpty);
  });
}
