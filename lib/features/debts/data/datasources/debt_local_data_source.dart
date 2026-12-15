import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/features/debts/data/models/debt_model.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

/// Reads add the name of the member and the sum of the payments.
@lazySingleton
class DebtLocalDataSource extends LocalDataSource<Debt> {
  const DebtLocalDataSource() : super(Tables.debts);

  @override
  Debt fromRow(Row row) => DebtModel.fromRow(row);

  @override
  Future<Debt?> findById(DatabaseExecutor db, String id) async =>
      (await _query(db, where: 'WHERE d.id = ?', args: [id])).firstOrNull;

  /// Unpaid ones first, then by due date, then newest first.
  Future<List<Debt>> getAll(DatabaseExecutor db) => _query(db);

  Future<List<Debt>> _query(
    DatabaseExecutor db, {
    String where = '',
    List<Object?> args = const [],
  }) async {
    final rows = await db.rawQuery('''
      SELECT d.*, m.name AS member_name,
        COALESCE(SUM(p.amount_minor), 0) AS paid_minor
      FROM debts d
      LEFT JOIN family_members m ON m.id = d.member_id
      LEFT JOIN debt_payments p ON p.debt_id = d.id
      $where
      GROUP BY d.id
      ORDER BY paid_minor >= d.amount_minor, d.due_date IS NULL, d.due_date,
        d.borrowed_date DESC, d.created_at DESC, d.id
      ''', args);
    return rows.map(fromRow).toList();
  }
}

@lazySingleton
class DebtPaymentLocalDataSource extends LocalDataSource<DebtPayment> {
  const DebtPaymentLocalDataSource() : super(Tables.debtPayments);

  @override
  List<String> get insertTimestamps => const ['created_at'];

  @override
  DebtPayment fromRow(Row row) => DebtModel.paymentFromRow(row);

  /// Newest first, with the account that the money came from.
  Future<List<DebtPayment>> findByDebt(
    DatabaseExecutor db,
    String debtId,
  ) async {
    final rows = await db.rawQuery(
      '''
      SELECT p.*, a.name AS account_name
      FROM debt_payments p
      LEFT JOIN transactions t ON t.id = p.transaction_id
      LEFT JOIN accounts a ON a.id = t.account_id
      WHERE p.debt_id = ?
      ORDER BY p.payment_date DESC, p.created_at DESC, p.id
      ''',
      [debtId],
    );
    return rows.map(fromRow).toList();
  }

  Future<void> deleteByDebt(DatabaseExecutor db, String debtId) =>
      db.delete(table, where: 'debt_id = ?', whereArgs: [debtId]);

  /// Does nothing when the transaction is not a payment.
  Future<void> deleteByTransaction(DatabaseExecutor db, String transactionId) =>
      db.delete(table, where: 'transaction_id = ?', whereArgs: [transactionId]);
}
