import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/features/accounts/data/models/account_model.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

@lazySingleton
class AccountLocalDataSource extends LocalDataSource<Account> {
  const AccountLocalDataSource() : super(Tables.accounts);

  @override
  Account fromRow(Row row) => AccountModel.fromRow(row);

  /// Balances by account id, for one account or all of them.
  Future<Map<String, int>> balances(
    DatabaseExecutor db, {
    String? accountId,
  }) async {
    final rows = await db.rawQuery(
      '''
      SELECT a.id, a.opening_balance_minor + COALESCE(SUM(
        CASE
          WHEN t.type = 'income' OR t.transfer_direction = 'in'
            THEN t.amount_minor
          ELSE -t.amount_minor
        END
      ), 0) AS balance
      FROM accounts a
      LEFT JOIN transactions t
        ON t.account_id = a.id AND t.deleted_at IS NULL
      ${accountId == null ? '' : 'WHERE a.id = ?'}
      GROUP BY a.id
    ''',
      [?accountId],
    );
    return {
      for (final row in rows) row['id']! as String: row['balance']! as int,
    };
  }

  Future<AccountSummary> getSummary(DatabaseExecutor db, String id) async {
    final account = await getById(db, id);
    final rows = await db.rawQuery(
      '''
      SELECT CASE type
          WHEN 'transfer' THEN transfer_direction
          WHEN 'debt' THEN 'debt_' || transfer_direction
          ELSE type
        END AS kind,
        SUM(amount_minor) AS total
      FROM transactions
      WHERE account_id = ? AND deleted_at IS NULL
      GROUP BY kind
      ''',
      [id],
    );
    final totals = {for (final row in rows) row['kind']: row['total']! as int};
    return AccountSummary(
      account: account,
      incomeMinor: totals['income'] ?? 0,
      expenseMinor: totals['expense'] ?? 0,
      transferInMinor: totals['in'] ?? 0,
      transferOutMinor: totals['out'] ?? 0,
      borrowedMinor: totals['debt_in'] ?? 0,
      repaidMinor: totals['debt_out'] ?? 0,
      isInUse: await isInUse(db, id),
    );
  }

  /// Also changes the borrowed money, because it is paid from the accounts.
  Future<void> changeCurrency(
    DatabaseExecutor db, {
    required String from,
    required String to,
  }) async {
    for (final table in [table, Tables.debts]) {
      await db.update(
        table,
        {'currency_code': to, 'updated_at': utcTimestamp()},
        where: 'currency_code = ?',
        whereArgs: [from],
      );
    }
  }

  /// Whether any record has amounts in this account's currency.
  Future<bool> isInUse(DatabaseExecutor db, String id) async {
    final rows = await db.rawQuery(
      '''
      SELECT EXISTS(SELECT 1 FROM transactions WHERE account_id = ?1)
        OR EXISTS(SELECT 1 FROM recurring_schedules WHERE account_id = ?1)
        OR EXISTS(SELECT 1 FROM income_sources WHERE account_id = ?1)
        AS in_use
      ''',
      [id],
    );
    return rows.first['in_use'] == 1;
  }
}
