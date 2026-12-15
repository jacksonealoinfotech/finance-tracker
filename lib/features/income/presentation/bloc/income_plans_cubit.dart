import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/income/domain/repositories/income_source_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// All income sources, hidden ones included.
@injectable
class IncomePlansCubit extends LoadCubit<List<IncomePlan>> {
  IncomePlansCubit(this._repository) : super(_repository.changes);

  final IncomeSourceRepository _repository;

  @override
  Future<Result<List<IncomePlan>>> fetch() =>
      _repository.getPlans(includeInactive: true);
}
