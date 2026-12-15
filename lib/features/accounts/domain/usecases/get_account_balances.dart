import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/usecases/usecase.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:injectable/injectable.dart';

typedef AccountBalance = ({Account account, int balanceMinor});

/// All accounts with their current balances, hidden ones included.
@injectable
class GetAccountBalances implements UseCase<List<AccountBalance>, NoParams> {
  const GetAccountBalances(this._repository);

  final AccountRepository _repository;

  @override
  Future<Result<List<AccountBalance>>> call(NoParams params) async {
    final accounts = await _repository.getAccounts(includeInactive: true);
    final balances = await _repository.getBalances();

    return switch ((accounts, balances)) {
      (Success(data: final accounts), Success(data: final balances)) =>
        Result.success([
          for (final account in accounts)
            (account: account, balanceMinor: balances[account.id] ?? 0),
        ]),
      (FailureResult(:final failure), _) ||
      (_, FailureResult(:final failure)) => Result.failure(failure),
    };
  }
}

extension AccountBalanceTotals on List<AccountBalance> {
  /// Total balance by currency code, without hidden accounts. Different
  /// currencies cannot be added up.
  Map<String, int> get totalsByCurrency {
    final totals = <String, int>{};
    for (final (:account, :balanceMinor) in this) {
      if (!account.isActive) continue;
      totals.update(
        account.currencyCode,
        (total) => total + balanceMinor,
        ifAbsent: () => balanceMinor,
      );
    }
    return totals;
  }
}
