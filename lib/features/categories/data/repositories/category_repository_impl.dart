import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/categories/data/datasources/category_local_data_source.dart';
import 'package:finanace_tracker/features/categories/data/models/category_model.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

@LazySingleton(as: CategoryRepository)
class CategoryRepositoryImpl implements CategoryRepository {
  CategoryRepositoryImpl(this._database, this._categories);

  final AppDatabase _database;
  final CategoryLocalDataSource _categories;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<TransactionCategory>> createCategory(CategoryDraft draft) =>
      databaseCall(
        () => _database.transaction((txn) async {
          await _rejectSameName(txn, draft);
          final id = await _categories.insert(txn, CategoryModel.toRow(draft));
          return _categories.getById(txn, id);
        }),
      );

  @override
  Future<Result<TransactionCategory>> updateCategory(
    String id,
    CategoryDraft draft,
  ) => databaseCall(
    () => _database.transaction((txn) async {
      final current = await _categories.getById(txn, id);
      // Salary and EMI payments rely on their default category.
      if (current.isDefault && current.type != draft.type) {
        throw const ValidationException(
          message: 'The type of a default category cannot change.',
        );
      }
      await _rejectLoop(txn, id, draft.parentId);
      await _rejectSameName(txn, draft, exceptId: id);
      await _categories.update(txn, id, CategoryModel.toRow(draft));
      return _categories.getById(txn, id);
    }),
  );

  Future<void> _rejectSameName(
    DatabaseExecutor db,
    CategoryDraft draft, {
    String? exceptId,
  }) async {
    final existing = await _categories.findSameName(
      db,
      draft,
      exceptId: exceptId,
    );
    if (existing == null) return;
    throw ValidationException(
      message: existing.isActive
          ? 'You already have a category named ${existing.name}.'
          : 'You already have a hidden category named ${existing.name}. '
                'Show it again instead.',
      code: DatabaseErrorCodes.duplicate,
    );
  }

  /// A category must not end up inside one of its own subcategories.
  Future<void> _rejectLoop(
    DatabaseExecutor db,
    String id,
    String? parentId,
  ) async {
    var ancestorId = parentId;
    while (ancestorId != null) {
      if (ancestorId == id) {
        throw const ValidationException(
          message: 'A category cannot be inside itself.',
        );
      }
      ancestorId = (await _categories.getById(db, ancestorId)).parentId;
    }
  }

  @override
  Future<Result<void>> setCategoryActive(String id, {required bool isActive}) =>
      databaseCall(
        () => _database.transaction(
          (txn) => _categories.update(txn, id, {'is_active': isActive ? 1 : 0}),
        ),
      );

  @override
  Future<Result<void>> deleteCategory(String id, {String? moveToId}) =>
      databaseCall(
        () => _database.transaction((txn) async {
          final category = await _categories.getById(txn, id);
          if (category.isDefault) {
            throw const ValidationException(
              message: 'Default categories can be hidden, not deleted.',
            );
          }
          if (moveToId == null) {
            if ((await _categories.getUsage(txn, id)).hasRecords) {
              throw const ValidationException(
                message: 'Choose a category for the records that use this one.',
                code: DatabaseErrorCodes.linkedRecord,
              );
            }
          } else if (moveToId == id ||
              (await _categories.getById(txn, moveToId)).type !=
                  category.type) {
            throw const ValidationException(
              message: 'Choose another category of the same type.',
            );
          }

          await _categories.moveRecords(
            txn,
            fromId: id,
            // Deleted transactions still refer to a category.
            toId:
                moveToId ??
                switch (category.type) {
                  CategoryType.income => DefaultCategoryIds.otherIncome,
                  CategoryType.expense => DefaultCategoryIds.otherExpenses,
                },
          );
          await _categories.deleteBudgets(txn, id);
          await _categories.delete(txn, id);
        }),
      );

  @override
  Future<Result<CategoryUsage>> getUsage(String id) => databaseCall(
    () async => _categories.getUsage(await _database.connection, id),
  );

  @override
  Future<Result<TransactionCategory>> getCategory(String id) => databaseCall(
    () async => _categories.getById(await _database.connection, id),
  );

  @override
  Future<Result<List<TransactionCategory>>> getCategories({
    CategoryType? type,
    bool includeInactive = false,
  }) => databaseCall(() async {
    final conditions = [
      if (type != null) 'type = ?',
      if (!includeInactive) 'is_active = 1',
    ];
    return _categories.find(
      await _database.connection,
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: [?type?.code],
      orderBy: 'name, id',
    );
  });
}
