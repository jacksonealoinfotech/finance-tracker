import 'dart:async';

import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:injectable/injectable.dart';

/// The accounts to choose from, and what moved this month for the chosen one,
/// or for all when [accountId] is `null`.
typedef TransferOverview = ({
  List<Account> accounts,
  String? accountId,
  List<TransferTotals> thisMonth,
});

@injectable
class TransferOverviewCubit extends LoadCubit<TransferOverview> {
  TransferOverviewCubit(this._transactions, this._accounts)
    : super(_transactions.changes);

  final TransactionRepository _transactions;
  final AccountRepository _accounts;
  String? _accountId;

  @override
  Future<Result<TransferOverview>> fetch() async {
    final accountId = _accountId;
    final today = CalendarDate.today();
    final accounts = await _accounts.getAccounts();
    final totals = await _transactions.getTransferTotals(
      from: CalendarDate(today.year, today.month, 1),
      to: CalendarDate(today.year, today.month + 1, 0),
      accountId: accountId,
    );

    return switch ((accounts, totals)) {
      (Success(data: final accounts), Success(data: final totals)) =>
        Result.success((
          accounts: accounts,
          accountId: accountId,
          thisMonth: totals,
        )),
      (FailureResult(:final failure), _) ||
      (_, FailureResult(:final failure)) => Result.failure(failure),
    };
  }

  /// `null` shows all accounts.
  void showAccount(String? id) {
    _accountId = id;
    unawaited(load());
  }
}
