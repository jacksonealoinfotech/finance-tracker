import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/budgets/data/datasources/budget_alert_local_data_source.dart';
import 'package:finanace_tracker/features/budgets/data/datasources/budget_local_data_source.dart';
import 'package:finanace_tracker/features/budgets/data/models/budget_model.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/budgets/domain/repositories/budget_repository.dart';
import 'package:finanace_tracker/features/categories/data/datasources/category_local_data_source.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/transactions/data/datasources/transaction_local_data_source.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

@LazySingleton(as: BudgetRepository)
class BudgetRepositoryImpl implements BudgetRepository {
  BudgetRepositoryImpl(
    this._database,
    this._budgets,
    this._categories,
    this._transactions,
    this._alerts,
  );

  final AppDatabase _database;
  final BudgetLocalDataSource _budgets;
  final CategoryLocalDataSource _categories;
  final TransactionLocalDataSource _transactions;
  final BudgetAlertLocalDataSource _alerts;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<Budget>> createBudget(BudgetDraft draft) => databaseCall(
    () => _database.transaction((txn) async {
      await _requireExpenseCategory(txn, draft.categoryId);
      await _rejectDuplicate(txn, draft);
      final id = await _budgets.insert(txn, BudgetModel.toRow(draft));
      return _budgets.getById(txn, id);
    }),
  );

  @override
  Future<Result<Budget>> updateBudget(String id, BudgetDraft draft) =>
      databaseCall(
        () => _database.transaction((txn) async {
          await _requireExpenseCategory(txn, draft.categoryId);
          await _rejectDuplicate(txn, draft, exceptId: id);
          await _budgets.update(txn, id, BudgetModel.toRow(draft));
          return _budgets.getById(txn, id);
        }),
      );

  Future<void> _requireExpenseCategory(
    DatabaseExecutor db,
    String? categoryId,
  ) async {
    if (categoryId == null) return;
    final category = await _categories.getById(db, categoryId);
    if (category.type != CategoryType.expense) {
      throw const ValidationException(
        message: 'A budget needs an expense category.',
      );
    }
  }

  /// Two limits for the same spending would contradict each other.
  Future<void> _rejectDuplicate(
    DatabaseExecutor db,
    BudgetDraft draft, {
    String? exceptId,
  }) async {
    final same = await _budgets.find(
      db,
      // IS also matches NULL, the budget over all spending.
      where: 'is_active = 1 AND period = ? AND category_id IS ?',
      whereArgs: [draft.period.code, draft.categoryId],
    );
    if (same.any((budget) => budget.id != exceptId)) {
      throw const ValidationException(
        message: 'There is already a budget for this.',
        code: DatabaseErrorCodes.duplicate,
      );
    }
  }

  @override
  Future<Result<void>> setBudgetActive(String id, {required bool isActive}) =>
      databaseCall(
        () => _database.transaction((txn) async {
          if (isActive) {
            final budget = await _budgets.getById(txn, id);
            await _rejectDuplicate(txn, budget, exceptId: id);
          }
          await _budgets.update(txn, id, {'is_active': isActive ? 1 : 0});
        }),
      );

  @override
  Future<Result<void>> deleteBudget(String id) => databaseCall(
    () => _database.transaction((txn) => _budgets.delete(txn, id)),
  );

  @override
  Future<Result<Budget>> getBudget(String id) => databaseCall(
    () async => _budgets.getById(await _database.connection, id),
  );

  @override
  Future<Result<List<Budget>>> getBudgets({bool includeInactive = false}) =>
      databaseCall(
        () async => _budgets.find(
          await _database.connection,
          where: includeInactive ? null : 'is_active = 1',
          orderBy: 'name COLLATE NOCASE, id',
        ),
      );

  @override
  Future<Result<List<BudgetProgress>>> getMonthlyProgress({
    required CalendarDate month,
    required String currencyCode,
  }) => databaseCall(() async {
    final db = await _database.connection;
    final from = CalendarDate(month.year, month.month, 1);
    final to = CalendarDate(month.year, month.month + 1, 0);
    final budgets = await _budgets.find(
      db,
      where:
          'is_active = 1 AND period = ? AND start_date <= ? '
          'AND (end_date IS NULL OR end_date >= ?)',
      whereArgs: [BudgetPeriod.monthly.code, '$to', '$from'],
    );
    if (budgets.isEmpty) return const [];

    final categories = {
      for (final category in await _categories.find(db)) category.id: category,
    };
    final expenses = await _transactions.expensesByCategory(
      db,
      from: from,
      to: to,
      currencyCode: currencyCode,
    );

    var total = 0;
    final spent = <String, int>{};
    for (final expense in expenses) {
      total += expense.amountMinor;
      // Count it for the category itself and for every category above it.
      String? id = expense.categoryId;
      while (id != null) {
        spent[id] = (spent[id] ?? 0) + expense.amountMinor;
        id = categories[id]?.parentId;
      }
    }

    BudgetProgress progressOf(Budget budget) {
      final category = categories[budget.categoryId];
      return BudgetProgress(
        budget: budget,
        spentMinor: category == null ? total : spent[category.id] ?? 0,
        categoryName: category?.name,
        categoryIcon: category?.icon,
      );
    }

    return budgets.map(progressOf).toList()..sort(
      (a, b) => (a.categoryName ?? '').toLowerCase().compareTo(
        (b.categoryName ?? '').toLowerCase(),
      ),
    );
  });

  @override
  Future<Result<Set<BudgetAlert>>> getAlerts(CalendarDate month) =>
      databaseCall(
        () async => _alerts.getAll(await _database.connection, month),
      );

  @override
  Future<Result<void>> saveAlerts(
    CalendarDate month, {
    required Set<BudgetAlert> added,
    required Set<BudgetAlert> removed,
  }) => databaseCall(
    () => _database.transaction((txn) async {
      for (final alert in removed) {
        await _alerts.remove(txn, month, alert);
      }
      for (final alert in added) {
        await _alerts.add(txn, month, alert);
      }
    }),
  );
}
