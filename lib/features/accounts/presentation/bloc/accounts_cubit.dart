import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/usecases/usecase.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/accounts/domain/usecases/get_account_balances.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

@injectable
class AccountsCubit extends LoadCubit<List<AccountBalance>> {
  AccountsCubit(AccountRepository repository, this._getBalances)
    : super(repository.changes);

  final GetAccountBalances _getBalances;

  @override
  Future<Result<List<AccountBalance>>> fetch() =>
      _getBalances(const NoParams());
}
