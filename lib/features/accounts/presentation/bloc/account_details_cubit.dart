import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

@injectable
class AccountDetailsCubit extends LoadCubit<AccountSummary> {
  AccountDetailsCubit(this._repository, @factoryParam this._id)
    : super(_repository.changes);

  final AccountRepository _repository;
  final String _id;

  @override
  Future<Result<AccountSummary>> fetch() => _repository.getSummary(_id);

  Future<Result<void>> setHidden({required bool isHidden}) =>
      _repository.setAccountActive(_id, isActive: !isHidden);

  Future<Result<void>> delete() => finish(() => _repository.deleteAccount(_id));
}
