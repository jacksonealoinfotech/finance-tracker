import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/accounts/data/datasources/account_local_data_source.dart';
import 'package:finanace_tracker/features/debts/data/datasources/debt_local_data_source.dart';
import 'package:finanace_tracker/features/debts/data/models/debt_model.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/features/debts/domain/repositories/debt_repository.dart';
import 'package:finanace_tracker/features/transactions/data/datasources/transaction_local_data_source.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

@LazySingleton(as: DebtRepository)
class DebtRepositoryImpl implements DebtRepository {
  DebtRepositoryImpl(
    this._database,
    this._debts,
    this._payments,
    this._transactions,
    this._accounts,
  );

  final AppDatabase _database;
  final DebtLocalDataSource _debts;
  final DebtPaymentLocalDataSource _payments;
  final TransactionLocalDataSource _transactions;
  final AccountLocalDataSource _accounts;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<Debt>> createDebt(
    DebtDraft draft, {
    required String currencyCode,
    String? receivedInAccountId,
    int alreadyPaidMinor = 0,
  }) => databaseCall(
    () => _database.transaction((txn) async {
      if (alreadyPaidMinor > draft.amountMinor) {
        throw const ValidationException(
          message: 'You cannot have paid more than you borrowed.',
        );
      }
      final id = await _debts.insert(txn, {
        ...DebtModel.toRow(draft),
        'currency_code': currencyCode,
      });
      final debt = await _debts.getById(txn, id);
      if (receivedInAccountId != null) {
        await _insertTransaction(
          txn,
          debt,
          TransferDirection.incoming,
          accountId: receivedInAccountId,
          amountMinor: debt.amountMinor,
          date: debt.borrowedOn,
        );
      }
      if (alreadyPaidMinor != 0) {
        await _payments.insert(txn, {
          'debt_id': id,
          'amount_minor': alreadyPaidMinor,
          'payment_date': '${CalendarDate.today()}',
          'notes': 'Already paid',
        });
      }
      return _debts.getById(txn, id);
    }),
  );

  @override
  Future<Result<Debt>> updateDebt(String id, DebtDraft draft) => databaseCall(
    () => _database.transaction((txn) async {
      final current = await _debts.getById(txn, id);
      if (draft.amountMinor < current.paidMinor) {
        throw const ValidationException(
          message: 'You already paid back more than this amount.',
        );
      }
      await _debts.update(txn, id, DebtModel.toRow(draft));

      for (final transaction in await _linkedTransactions(txn, id)) {
        final direction = transaction.transferDirection!;
        await _transactions.update(txn, transaction.id, {
          'description': DebtModel.description(direction, draft.lenderName),
          'member_id': draft.memberId,
          if (direction == TransferDirection.incoming) ...{
            'amount_minor': draft.amountMinor,
            'transaction_date': '${draft.borrowedOn}',
          },
        });
      }
      return _debts.getById(txn, id);
    }),
  );

  @override
  Future<Result<void>> deleteDebt(String id) => databaseCall(
    () => _database.transaction((txn) async {
      await _payments.deleteByDebt(txn, id);
      for (final transaction in await _linkedTransactions(txn, id)) {
        await _deleteTransaction(txn, transaction.id);
      }
      await _debts.delete(txn, id);
    }),
  );

  @override
  Future<Result<Debt>> getDebt(String id) =>
      databaseCall(() async => _debts.getById(await _database.connection, id));

  @override
  Future<Result<List<Debt>>> getDebts({bool unpaidOnly = false}) =>
      databaseCall(() async {
        final debts = await _debts.getAll(await _database.connection);
        return [
          for (final debt in debts)
            if (!unpaidOnly || !debt.isPaid) debt,
        ];
      });

  @override
  Future<Result<Debt>> addPayment({
    required String debtId,
    required int amountMinor,
    required CalendarDate date,
    String? accountId,
    String? notes,
  }) => databaseCall(
    () => _database.transaction((txn) async {
      final debt = await _debts.getById(txn, debtId);
      if (amountMinor > debt.remainingMinor) {
        throw const ValidationException(
          message: 'This is more than what is left to pay.',
        );
      }
      final transactionId = accountId == null
          ? null
          : await _insertTransaction(
              txn,
              debt,
              TransferDirection.outgoing,
              accountId: accountId,
              amountMinor: amountMinor,
              date: date,
              notes: notes,
            );
      await _payments.insert(txn, {
        'debt_id': debtId,
        'amount_minor': amountMinor,
        'payment_date': '$date',
        'transaction_id': transactionId,
        'notes': optionalText(notes),
      });
      return _debts.getById(txn, debtId);
    }),
  );

  @override
  Future<Result<void>> removePayment(String id) => databaseCall(
    () => _database.transaction((txn) async {
      final payment = await _payments.getById(txn, id);
      await _payments.delete(txn, id);
      final transactionId = payment.transactionId;
      if (transactionId != null) await _deleteTransaction(txn, transactionId);
    }),
  );

  @override
  Future<Result<List<DebtPayment>>> getPayments(String debtId) => databaseCall(
    () async => _payments.findByDebt(await _database.connection, debtId),
  );

  Future<String> _insertTransaction(
    DatabaseExecutor txn,
    Debt debt,
    TransferDirection direction, {
    required String accountId,
    required int amountMinor,
    required CalendarDate date,
    String? notes,
  }) async {
    final account = await _accounts.getById(txn, accountId);
    if (account.currencyCode != debt.currencyCode) {
      throw ValidationException(
        message: 'Choose an account in ${debt.currencyCode}.',
      );
    }
    return _transactions.insert(txn, {
      'type': TransactionType.debt.code,
      'transfer_direction': direction.code,
      'debt_id': debt.id,
      'account_id': accountId,
      'member_id': debt.memberId,
      'amount_minor': amountMinor,
      'description': DebtModel.description(direction, debt.lenderName),
      'transaction_date': '$date',
      'notes': optionalText(notes),
    });
  }

  Future<List<FinanceTransaction>> _linkedTransactions(
    DatabaseExecutor txn,
    String debtId,
  ) => _transactions.find(
    txn,
    where: 'debt_id = ? AND deleted_at IS NULL',
    whereArgs: [debtId],
  );

  /// Unlinked, so that the deleted row does not hold on to the debt.
  Future<void> _deleteTransaction(DatabaseExecutor txn, String id) =>
      _transactions.update(txn, id, {
        'deleted_at': utcTimestamp(),
        'debt_id': null,
      });
}
