import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/income/domain/repositories/income_source_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

@injectable
class IncomeSourceDetailsCubit extends LoadCubit<IncomePlan> {
  IncomeSourceDetailsCubit(this._repository, @factoryParam this._id)
    : super(_repository.changes);

  final IncomeSourceRepository _repository;
  final String _id;

  @override
  Future<Result<IncomePlan>> fetch() => _repository.getPlan(_id);

  Future<Result<void>> setHidden({required bool isHidden}) =>
      _repository.setSourceActive(_id, isActive: !isHidden);

  Future<Result<void>> delete() => finish(() => _repository.deleteSource(_id));
}
