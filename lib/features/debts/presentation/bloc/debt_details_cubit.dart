import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/features/debts/domain/repositories/debt_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// [accounts] are those that a payment can come from.
typedef DebtDetails = ({
  CalendarDate today,
  Debt debt,
  List<DebtPayment> payments,
  List<Account> accounts,
});

/// One debt with its payments.
@injectable
class DebtDetailsCubit extends LoadCubit<DebtDetails> {
  DebtDetailsCubit(this._debts, this._accounts, @factoryParam this._id)
    : super(_debts.changes);

  final DebtRepository _debts;
  final AccountRepository _accounts;
  final String _id;

  @override
  Future<Result<DebtDetails>> fetch() async {
    final debt = await _debts.getDebt(_id);
    final payments = await _debts.getPayments(_id);
    final accounts = await _accounts.getAccounts();
    return switch ((debt, payments, accounts)) {
      (
        Success(data: final debt),
        Success(data: final payments),
        Success(data: final accounts),
      ) =>
        Result.success((
          today: CalendarDate.today(),
          debt: debt,
          payments: payments,
          accounts: [
            for (final account in accounts)
              if (account.currencyCode == debt.currencyCode) account,
          ],
        )),
      (FailureResult(:final failure), _, _) ||
      (_, FailureResult(:final failure), _) ||
      (_, _, FailureResult(:final failure)) => Result.failure(failure),
    };
  }

  Future<Result<Debt>> pay({
    required int amountMinor,
    required CalendarDate date,
    String? accountId,
    String? notes,
  }) => finish(
    () => _debts.addPayment(
      debtId: _id,
      amountMinor: amountMinor,
      date: date,
      accountId: accountId,
      notes: notes,
    ),
  );

  Future<Result<void>> removePayment(String paymentId) =>
      _debts.removePayment(paymentId);

  Future<Result<void>> delete() => finish(() => _debts.deleteDebt(_id));
}
