import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';

/// Money that actually moved. Expected payments belong to the schedules.
abstract interface class TransactionRepository {
  /// Emits when stored data may have changed, so that screens can reload.
  Stream<void> get changes;

  Future<Result<FinanceTransaction>> createTransaction(TransactionDraft draft);

  /// Updates income or an expense. If it came from a scheduled payment, that
  /// payment's actual amount and date change with it.
  Future<Result<FinanceTransaction>> updateTransaction(
    String id,
    TransactionDraft draft,
  );

  /// Saves both sides of a transfer together.
  Future<Result<Transfer>> createTransfer(TransferDraft draft);

  /// Updates both sides of a transfer together.
  Future<Result<Transfer>> updateTransfer(String groupId, TransferDraft draft);

  Future<Result<Transfer>> getTransfer(String groupId);

  /// Hides a transaction and removes it from all balances and totals. Deletes
  /// both sides of a transfer, makes a scheduled payment pending again, and
  /// removes a payment for borrowed money, so that it is owed again.
  Future<Result<void>> deleteTransaction(String id);

  Future<Result<TransactionEntry>> getTransaction(String id);

  /// Newest first, without deleted transactions. A transfer is one entry.
  Future<Result<List<TransactionEntry>>> getTransactions({
    TransactionFilter filter = const TransactionFilter(),
    PageRequest page = const PageRequest(),
  });

  /// Totals for accounts in one currency, from the first to the last day.
  Future<Result<TransactionTotals>> getTotals({
    required CalendarDate from,
    required CalendarDate to,
    required String currencyCode,
  });

  /// Transfers from the first to the last day, by currency. Counts both sides,
  /// or only the side of [accountId]. Empty when nothing moved.
  Future<Result<List<TransferTotals>>> getTransferTotals({
    required CalendarDate from,
    required CalendarDate to,
    String? accountId,
  });

  /// Expenses by category, largest first. Adds up to the expenses of
  /// [getTotals] for the same period and currency.
  Future<Result<List<CategoryTotal>>> getExpensesByCategory({
    required CalendarDate from,
    required CalendarDate to,
    required String currencyCode,
  });
}
