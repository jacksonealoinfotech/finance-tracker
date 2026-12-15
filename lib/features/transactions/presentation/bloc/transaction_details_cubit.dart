import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/usecases/usecase.dart';
import 'package:finanace_tracker/features/accounts/domain/usecases/get_account_balances.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:injectable/injectable.dart';

/// [transferAccounts] has both accounts of a transfer with their balances now,
/// the sending one first. It is empty for other transactions.
typedef TransactionDetails = ({
  TransactionEntry entry,
  List<AccountBalance> transferAccounts,
});

@injectable
class TransactionDetailsCubit extends LoadCubit<TransactionDetails> {
  TransactionDetailsCubit(
    this._repository,
    this._getBalances,
    @factoryParam this._id,
  ) : super(_repository.changes);

  final TransactionRepository _repository;
  final GetAccountBalances _getBalances;
  final String _id;

  @override
  Future<Result<TransactionDetails>> fetch() async {
    final entry = await _repository.getTransaction(_id);
    if (entry case Success(data: final entry)
        when entry.transaction.type == TransactionType.transfer) {
      final balances = await _getBalances(const NoParams());
      return balances.map(
        (items) => (
          entry: entry,
          transferAccounts: [
            for (final id in [entry.transaction.accountId, entry.toAccountId])
              ...items.where((item) => item.account.id == id),
          ],
        ),
      );
    }
    return entry.map((entry) => (entry: entry, transferAccounts: const []));
  }

  Future<Result<void>> delete() =>
      finish(() => _repository.deleteTransaction(_id));
}
