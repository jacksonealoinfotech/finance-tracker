import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';

/// Borrowed money and the payments for it.
///
/// Money that enters or leaves an account changes its balance, but is neither
/// income nor an expense.
abstract interface class DebtRepository {
  /// Emits when stored data may have changed, so that screens can reload.
  Stream<void> get changes;

  /// [receivedInAccountId] is the account that the money went into, if any.
  /// [alreadyPaidMinor] was paid before the debt was added, and changes no
  /// account.
  Future<Result<Debt>> createDebt(
    DebtDraft draft, {
    required String currencyCode,
    String? receivedInAccountId,
    int alreadyPaidMinor = 0,
  });

  /// Updates a debt, and the transactions that belong to it. The amount cannot
  /// be less than what is already paid.
  Future<Result<Debt>> updateDebt(String id, DebtDraft draft);

  /// Deletes a debt with its payments, and undoes their effect on accounts.
  Future<Result<void>> deleteDebt(String id);

  Future<Result<Debt>> getDebt(String id);

  /// Unpaid ones first: those with the earliest due date, then the others,
  /// newest first.
  Future<Result<List<Debt>>> getDebts({bool unpaidOnly = false});

  /// Records a payment, at most what is left, and returns the updated debt.
  /// With an [accountId], the money leaves that account.
  Future<Result<Debt>> addPayment({
    required String debtId,
    required int amountMinor,
    required CalendarDate date,
    String? accountId,
    String? notes,
  });

  /// Removes a payment. If it came from an account, the money goes back.
  Future<Result<void>> removePayment(String id);

  /// Newest first.
  Future<Result<List<DebtPayment>>> getPayments(String debtId);
}
