import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/accounts/data/datasources/account_local_data_source.dart';
import 'package:finanace_tracker/features/accounts/data/models/account_model.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: AccountRepository)
class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._database, this._accounts);

  final AppDatabase _database;
  final AccountLocalDataSource _accounts;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<Account>> createAccount(AccountDraft draft) => databaseCall(
    () => _database.transaction((txn) async {
      final id = await _accounts.insert(txn, AccountModel.toRow(draft));
      return _accounts.getById(txn, id);
    }),
  );

  @override
  Future<Result<Account>> updateAccount(String id, AccountDraft draft) =>
      databaseCall(
        () => _database.transaction((txn) async {
          final current = await _accounts.getById(txn, id);
          if (current.currencyCode != draft.currencyCode &&
              await _accounts.isInUse(txn, id)) {
            throw const ValidationException(
              message: 'The currency of an account in use cannot change.',
            );
          }
          await _accounts.update(txn, id, AccountModel.toRow(draft));
          return _accounts.getById(txn, id);
        }),
      );

  @override
  Future<Result<void>> changeCurrency({
    required String from,
    required String to,
  }) => databaseCall(
    () => _database.transaction(
      (txn) => _accounts.changeCurrency(txn, from: from, to: to),
    ),
  );

  @override
  Future<Result<void>> setAccountActive(String id, {required bool isActive}) =>
      databaseCall(
        () => _database.transaction(
          (txn) => _accounts.update(txn, id, {'is_active': isActive ? 1 : 0}),
        ),
      );

  @override
  Future<Result<void>> deleteAccount(String id) => databaseCall(
    () => _database.transaction((txn) => _accounts.delete(txn, id)),
  );

  @override
  Future<Result<Account>> getAccount(String id) => databaseCall(
    () async => _accounts.getById(await _database.connection, id),
  );

  @override
  Future<Result<AccountSummary>> getSummary(String id) => databaseCall(
    () async => _accounts.getSummary(await _database.connection, id),
  );

  @override
  Future<Result<List<Account>>> getAccounts({bool includeInactive = false}) =>
      databaseCall(
        () async => _accounts.find(
          await _database.connection,
          where: includeInactive ? null : 'is_active = 1',
          orderBy: 'name COLLATE NOCASE, id',
        ),
      );

  @override
  Future<Result<int>> getBalance(String id) => databaseCall(() async {
    final balances = await _accounts.balances(
      await _database.connection,
      accountId: id,
    );
    return balances[id] ?? (throw const NotFoundException());
  });

  @override
  Future<Result<Map<String, int>>> getBalances() =>
      databaseCall(() async => _accounts.balances(await _database.connection));
}
