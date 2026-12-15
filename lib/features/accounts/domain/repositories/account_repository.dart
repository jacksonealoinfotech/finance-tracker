import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';

abstract interface class AccountRepository {
  /// Emits when stored data may have changed, so that screens can reload.
  Stream<void> get changes;

  Future<Result<Account>> createAccount(AccountDraft draft);

  /// The currency cannot change once the account is in use.
  Future<Result<Account>> updateAccount(String id, AccountDraft draft);

  /// Moves every account in currency [from] to currency [to], with hidden ones.
  /// Amounts stay the same. All of them together, because transfers are only
  /// possible within one currency.
  Future<Result<void>> changeCurrency({
    required String from,
    required String to,
  });

  /// Hides or shows an account without touching its history.
  Future<Result<void>> setAccountActive(String id, {required bool isActive});

  /// Deletes an account that was never used. Others must be deactivated.
  Future<Result<void>> deleteAccount(String id);

  Future<Result<Account>> getAccount(String id);

  /// The account with everything that adds up to its balance.
  Future<Result<AccountSummary>> getSummary(String id);

  /// Sorted by name.
  Future<Result<List<Account>>> getAccounts({bool includeInactive = false});

  /// Opening balance plus actual transactions. Pending and overdue scheduled
  /// payments are not included.
  Future<Result<int>> getBalance(String id);

  /// The balance of every account, by account id.
  Future<Result<Map<String, int>>> getBalances();
}
