import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/usecases/get_account_balances.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';

/// What saving a transfer does to the balance of one account.
class BalanceChange extends Equatable {
  const BalanceChange({
    required this.account,
    required this.beforeMinor,
    required this.afterMinor,
  });

  final Account account;
  final int beforeMinor;
  final int afterMinor;

  /// Whether more money leaves than there is. Owing money is normal for a
  /// credit card.
  bool get isOverdrawn =>
      account.type != AccountType.creditCard &&
      afterMinor < 0 &&
      afterMinor < beforeMinor;

  @override
  List<Object?> get props => [account, beforeMinor, afterMinor];
}

/// The balances that change when this transfer is saved. When it replaces
/// [original], that one is undone first, so its accounts can be listed too.
List<BalanceChange> previewTransfer({
  required List<AccountBalance> balances,
  required String fromAccountId,
  required String toAccountId,
  required int amountMinor,
  TransactionEntry? original,
}) {
  final effects = <String, int>{};
  void move(String from, String to, int amount) {
    effects[from] = (effects[from] ?? 0) - amount;
    effects[to] = (effects[to] ?? 0) + amount;
  }

  move(fromAccountId, toAccountId, amountMinor);
  if (original case TransactionEntry(
    :final transaction,
    toAccountId: final originalTo?,
  )) {
    move(originalTo, transaction.accountId, transaction.amountMinor);
  }

  final byId = {for (final item in balances) item.account.id: item};
  return [
    for (final MapEntry(key: id, value: effect) in effects.entries)
      if (byId[id] case (:final account, :final balanceMinor) when effect != 0)
        BalanceChange(
          account: account,
          beforeMinor: balanceMinor,
          afterMinor: balanceMinor + effect,
        ),
  ];
}
