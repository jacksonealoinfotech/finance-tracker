import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';

abstract interface class CategoryRepository {
  /// Emits when stored data may have changed, so that screens can reload.
  Stream<void> get changes;

  Future<Result<TransactionCategory>> createCategory(CategoryDraft draft);

  /// The type cannot change for a default category or one that is in use.
  Future<Result<TransactionCategory>> updateCategory(
    String id,
    CategoryDraft draft,
  );

  /// Hides or shows a category. Existing transactions keep it.
  Future<Result<void>> setCategoryActive(String id, {required bool isActive});

  /// Deletes a custom category and its budgets. Its transactions and schedules
  /// go to [moveToId], which is required when there are any.
  Future<Result<void>> deleteCategory(String id, {String? moveToId});

  Future<Result<CategoryUsage>> getUsage(String id);

  Future<Result<TransactionCategory>> getCategory(String id);

  /// All levels in one list, sorted by name; use `parentId` to build a tree.
  Future<Result<List<TransactionCategory>>> getCategories({
    CategoryType? type,
    bool includeInactive = false,
  });
}
