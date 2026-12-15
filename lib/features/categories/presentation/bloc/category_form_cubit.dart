import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// A category to edit. [moveTargets] can take over its records.
typedef EditedCategory = ({
  TransactionCategory category,
  CategoryUsage usage,
  List<TransactionCategory> moveTargets,
});

/// The category to edit, or `null` for a new one.
@injectable
class CategoryFormCubit extends LoadCubit<EditedCategory?> {
  CategoryFormCubit(this._repository, @factoryParam this._categoryId)
    : super(_repository.changes);

  final CategoryRepository _repository;
  final String? _categoryId;

  @override
  Future<Result<EditedCategory?>> fetch() async {
    final id = _categoryId;
    if (id == null) return const Result.success(null);
    final category = await _repository.getCategory(id);
    final usage = await _repository.getUsage(id);
    final all = await _repository.getCategories();

    return switch ((category, usage, all)) {
      (
        Success(data: final category),
        Success(data: final usage),
        Success(data: final all),
      ) =>
        Result.success((
          category: category,
          usage: usage,
          moveTargets: [
            for (final other in all)
              if (other.type == category.type && other.id != id) other,
          ],
        )),
      (FailureResult(:final failure), _, _) ||
      (_, FailureResult(:final failure), _) ||
      (_, _, FailureResult(:final failure)) => Result.failure(failure),
    };
  }

  Future<Result<TransactionCategory>> save(CategoryDraft draft) => finish(
    () => switch (_categoryId) {
      final id? => _repository.updateCategory(id, draft),
      null => _repository.createCategory(draft),
    },
  );

  Future<Result<void>> setHidden(String id, {required bool isHidden}) =>
      _repository.setCategoryActive(id, isActive: !isHidden);

  Future<Result<void>> delete(String id, {String? moveToId}) =>
      finish(() => _repository.deleteCategory(id, moveToId: moveToId));
}
