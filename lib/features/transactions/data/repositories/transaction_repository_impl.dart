import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/accounts/data/datasources/account_local_data_source.dart';
import 'package:finanace_tracker/features/debts/data/datasources/debt_local_data_source.dart';
import 'package:finanace_tracker/features/schedules/data/datasources/occurrence_local_data_source.dart';
import 'package:finanace_tracker/features/transactions/data/datasources/transaction_local_data_source.dart';
import 'package:finanace_tracker/features/transactions/data/models/transaction_model.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

@LazySingleton(as: TransactionRepository)
class TransactionRepositoryImpl implements TransactionRepository {
  TransactionRepositoryImpl(
    this._database,
    this._transactions,
    this._accounts,
    this._occurrences,
    this._debtPayments,
  );

  final AppDatabase _database;
  final TransactionLocalDataSource _transactions;
  final AccountLocalDataSource _accounts;
  final OccurrenceLocalDataSource _occurrences;
  final DebtPaymentLocalDataSource _debtPayments;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<FinanceTransaction>> createTransaction(
    TransactionDraft draft,
  ) => databaseCall(
    () => _database.transaction((txn) async {
      final id = await _transactions.insert(txn, TransactionModel.toRow(draft));
      return _transactions.getById(txn, id);
    }),
  );

  @override
  Future<Result<FinanceTransaction>> updateTransaction(
    String id,
    TransactionDraft draft,
  ) => databaseCall(
    () => _database.transaction((txn) async {
      final current = await _transactions.getById(txn, id);
      if (current.type == TransactionType.transfer) {
        throw const ValidationException(
          message: 'A transfer must be edited as a whole.',
        );
      }
      if (current.type == TransactionType.debt) {
        throw const ValidationException(
          message: 'Borrowed money is edited on its own page.',
        );
      }

      final occurrenceId = current.scheduleOccurrenceId;
      if (occurrenceId != null) {
        if (current.type != draft.type) {
          throw const ValidationException(
            message: 'The type of a scheduled payment cannot change.',
          );
        }
        await _occurrences.update(txn, occurrenceId, {
          'actual_amount_minor': draft.amountMinor,
          'actual_transaction_date': '${draft.date}',
        });
      }

      await _transactions.update(txn, id, TransactionModel.toRow(draft));
      return _transactions.getById(txn, id);
    }),
  );

  @override
  Future<Result<Transfer>> createTransfer(TransferDraft draft) => databaseCall(
    () => _database.transaction((txn) async {
      await _checkAccounts(txn, draft);
      final groupId = newId();
      for (final direction in TransferDirection.values) {
        await _transactions.insert(txn, {
          ...TransactionModel.transferToRow(draft, direction),
          'transfer_group_id': groupId,
        });
      }
      return _transactions.getTransfer(txn, groupId);
    }),
  );

  @override
  Future<Result<Transfer>> updateTransfer(
    String groupId,
    TransferDraft draft,
  ) => databaseCall(
    () => _database.transaction((txn) async {
      await _checkAccounts(txn, draft);
      final current = await _transactions.getTransfer(txn, groupId);

      // Swapping the accounts would briefly put both sides on one account,
      // which the database refuses, so new rows replace the old ones.
      final now = utcTimestamp();
      for (final side in [current.outgoing, current.incoming]) {
        await _transactions.delete(txn, side.id);
      }
      for (final side in [current.outgoing, current.incoming]) {
        await txn.insert(_transactions.table, {
          ...TransactionModel.transferToRow(draft, side.transferDirection!),
          'id': side.id,
          'transfer_group_id': groupId,
          'created_at': side.createdAt.toIso8601String(),
          'updated_at': now,
        });
      }
      return _transactions.getTransfer(txn, groupId);
    }),
  );

  Future<void> _checkAccounts(DatabaseExecutor db, TransferDraft draft) async {
    if (draft.fromAccountId == draft.toAccountId) {
      throw const ValidationException(
        message: 'Choose two different accounts.',
      );
    }
    final from = await _accounts.getById(db, draft.fromAccountId);
    final to = await _accounts.getById(db, draft.toAccountId);
    if (from.currencyCode != to.currencyCode) {
      throw const ValidationException(
        message: 'Both accounts must use the same currency.',
      );
    }
  }

  @override
  Future<Result<Transfer>> getTransfer(String groupId) => databaseCall(
    () async => _transactions.getTransfer(await _database.connection, groupId),
  );

  @override
  Future<Result<void>> deleteTransaction(String id) => databaseCall(
    () => _database.transaction((txn) async {
      final current = await _transactions.getById(txn, id);
      final deleted = {'deleted_at': utcTimestamp()};

      final groupId = current.transferGroupId;
      if (groupId != null) {
        final transfer = await _transactions.getTransfer(txn, groupId);
        await _transactions.update(txn, transfer.outgoing.id, deleted);
        await _transactions.update(txn, transfer.incoming.id, deleted);
        return;
      }

      // Without its transaction, a payment for borrowed money is owed again.
      if (current.debtId != null) {
        await _debtPayments.deleteByTransaction(txn, id);
      }
      // Unlinked, so that the deleted row does not hold on to other records.
      await _transactions.update(txn, id, {
        ...deleted,
        'schedule_occurrence_id': null,
        'debt_id': null,
      });
      final occurrenceId = current.scheduleOccurrenceId;
      if (occurrenceId != null) await _occurrences.reopen(txn, occurrenceId);
    }),
  );

  @override
  Future<Result<TransactionEntry>> getTransaction(String id) => databaseCall(
    () async => _transactions.getEntry(await _database.connection, id),
  );

  @override
  Future<Result<List<TransactionEntry>>> getTransactions({
    TransactionFilter filter = const TransactionFilter(),
    PageRequest page = const PageRequest(),
  }) => databaseCall(
    () async => _transactions.search(await _database.connection, filter, page),
  );

  @override
  Future<Result<TransactionTotals>> getTotals({
    required CalendarDate from,
    required CalendarDate to,
    required String currencyCode,
  }) => databaseCall(
    () async => _transactions.totals(
      await _database.connection,
      from: from,
      to: to,
      currencyCode: currencyCode,
    ),
  );

  @override
  Future<Result<List<TransferTotals>>> getTransferTotals({
    required CalendarDate from,
    required CalendarDate to,
    String? accountId,
  }) => databaseCall(
    () async => _transactions.transferTotals(
      await _database.connection,
      from: from,
      to: to,
      accountId: accountId,
    ),
  );

  @override
  Future<Result<List<CategoryTotal>>> getExpensesByCategory({
    required CalendarDate from,
    required CalendarDate to,
    required String currencyCode,
  }) => databaseCall(
    () async => _transactions.expensesByCategory(
      await _database.connection,
      from: from,
      to: to,
      currencyCode: currencyCode,
    ),
  );
}
