import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// All categories, hidden ones included.
@injectable
class CategoriesCubit extends LoadCubit<List<TransactionCategory>> {
  CategoriesCubit(this._repository) : super(_repository.changes);

  final CategoryRepository _repository;

  @override
  Future<Result<List<TransactionCategory>>> fetch() =>
      _repository.getCategories(includeInactive: true);
}
