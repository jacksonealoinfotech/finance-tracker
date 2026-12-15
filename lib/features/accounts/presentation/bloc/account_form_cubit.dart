import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// The account to edit, or `null` for a new one.
@injectable
class AccountFormCubit extends LoadCubit<Account?> {
  AccountFormCubit(this._repository, @factoryParam this._accountId)
    : super(_repository.changes);

  final AccountRepository _repository;
  final String? _accountId;

  @override
  Future<Result<Account?>> fetch() async => switch (_accountId) {
    final id? => await _repository.getAccount(id),
    null => const Result.success(null),
  };

  Future<Result<Account>> save(AccountDraft draft) => switch (_accountId) {
    final id? => _repository.updateAccount(id, draft),
    null => _repository.createAccount(draft),
  };
}
