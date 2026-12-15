import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/transactions/data/models/transaction_model.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

/// Reads skip deleted transactions.
@lazySingleton
class TransactionLocalDataSource extends LocalDataSource<FinanceTransaction> {
  const TransactionLocalDataSource() : super(Tables.transactions);

  @override
  FinanceTransaction fromRow(Row row) => TransactionModel.fromRow(row);

  @override
  Future<FinanceTransaction?> findById(DatabaseExecutor db, String id) async {
    final matches = await find(
      db,
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    return matches.firstOrNull;
  }

  /// Throws a [NotFoundException] when the transfer does not exist.
  Future<Transfer> getTransfer(DatabaseExecutor db, String groupId) async {
    final sides = await find(
      db,
      where: 'transfer_group_id = ? AND deleted_at IS NULL',
      whereArgs: [groupId],
      // 'out' comes before 'in'.
      orderBy: 'transfer_direction DESC',
    );
    return switch (sides) {
      [final outgoing, final incoming] => Transfer(
        outgoing: outgoing,
        incoming: incoming,
      ),
      _ => throw const NotFoundException(),
    };
  }

  /// Throws a [NotFoundException] when there is no such transaction. Either
  /// side of a transfer finds the whole transfer.
  Future<TransactionEntry> getEntry(DatabaseExecutor db, String id) async {
    final entries = await _entries(
      db,
      ['(t.id = ? OR other.id = ?)'],
      [id, id],
    );
    return entries.firstOrNull ?? (throw const NotFoundException());
  }

  Future<List<TransactionEntry>> search(
    DatabaseExecutor db,
    TransactionFilter filter,
    PageRequest page,
  ) {
    final conditions = <String>[];
    final args = <Object?>[];

    void add(String condition, Object? value, {int times = 1}) {
      if (value == null) return;
      conditions.add(condition);
      args.addAll(List.filled(times, value));
    }

    add(
      '(t.account_id = ? OR other.account_id = ?)',
      filter.accountId,
      times: 2,
    );
    add('t.category_id = ?', filter.categoryId);
    add('t.income_source_id = ?', filter.incomeSourceId);
    if (filter.memberId == selfMemberId) {
      conditions.add("t.member_id IS NULL AND t.type <> 'transfer'");
    } else {
      add('t.member_id = ?', filter.memberId);
    }
    add('t.type = ?', filter.type?.code);
    add('t.transaction_date >= ?', filter.from?.toString());
    add('t.transaction_date <= ?', filter.to?.toString());

    final text = optionalText(filter.searchText);
    if (text != null) {
      // Escaped, so that % and _ are searched for literally.
      final escaped = text.replaceAllMapped(
        RegExp(r'[\\%_]'),
        (match) => '\\${match[0]}',
      );
      const columns = [
        't.description',
        't.notes',
        'c.name',
        'a.name',
        'other_account.name',
        'member.name',
      ];
      add(
        '(${columns.map((name) => "$name LIKE ? ESCAPE '\\'").join(' OR ')})',
        '%$escaped%',
        times: columns.length,
      );
    }
    return _entries(db, conditions, args, page: page);
  }

  Future<List<TransactionEntry>> _entries(
    DatabaseExecutor db,
    List<String> conditions,
    List<Object?> args, {
    PageRequest page = const PageRequest(limit: 1),
  }) async {
    // Only the outgoing side, so that a transfer is one entry.
    final where = [
      't.deleted_at IS NULL',
      "(t.type <> 'transfer' OR t.transfer_direction = 'out')",
      ...conditions,
    ].join(' AND ');
    final rows = await db.rawQuery(
      '''
      SELECT t.*,
        a.name AS account_name, a.currency_code,
        c.name AS category_name, c.icon AS category_icon,
        c.color AS category_color,
        other_account.id AS to_account_id,
        other_account.name AS to_account_name,
        source.name AS income_source_name,
        member.name AS member_name
      FROM transactions t
      JOIN accounts a ON a.id = t.account_id
      LEFT JOIN categories c ON c.id = t.category_id
      LEFT JOIN income_sources source ON source.id = t.income_source_id
      LEFT JOIN family_members member ON member.id = t.member_id
      LEFT JOIN transactions other
        ON other.transfer_group_id = t.transfer_group_id AND other.id <> t.id
      LEFT JOIN accounts other_account ON other_account.id = other.account_id
      WHERE $where
      ORDER BY t.transaction_date DESC, t.created_at DESC, t.id
      LIMIT ? OFFSET ?
      ''',
      [...args, page.limit, page.offset],
    );
    return rows.map(TransactionModel.entryFromRow).toList();
  }

  Future<TransactionTotals> totals(
    DatabaseExecutor db, {
    required CalendarDate from,
    required CalendarDate to,
    required String currencyCode,
  }) async {
    final rows = await db.rawQuery(
      '''
      SELECT t.type, SUM(t.amount_minor) AS total
      FROM transactions t
      JOIN accounts a ON a.id = t.account_id
      WHERE t.deleted_at IS NULL
        AND t.type IN ('income', 'expense')
        AND t.transaction_date BETWEEN ? AND ?
        AND a.currency_code = ?
      GROUP BY t.type
      ''',
      ['$from', '$to', currencyCode],
    );
    final byType = {for (final row in rows) row['type']: row['total']! as int};
    return TransactionTotals(
      incomeMinor: byType['income'] ?? 0,
      expenseMinor: byType['expense'] ?? 0,
    );
  }

  Future<List<TransferTotals>> transferTotals(
    DatabaseExecutor db, {
    required CalendarDate from,
    required CalendarDate to,
    String? accountId,
  }) async {
    final rows = await db.rawQuery(
      '''
      SELECT a.currency_code,
        SUM(CASE WHEN t.transfer_direction = 'in'
          THEN t.amount_minor ELSE 0 END) AS total_in,
        SUM(CASE WHEN t.transfer_direction = 'out'
          THEN t.amount_minor ELSE 0 END) AS total_out
      FROM transactions t
      JOIN accounts a ON a.id = t.account_id
      WHERE t.deleted_at IS NULL
        AND t.type = 'transfer'
        AND t.transaction_date BETWEEN ? AND ?
        ${accountId == null ? '' : 'AND t.account_id = ?'}
      GROUP BY a.currency_code
      ORDER BY a.currency_code
      ''',
      ['$from', '$to', ?accountId],
    );
    return [
      for (final row in rows)
        TransferTotals(
          currencyCode: row['currency_code']! as String,
          inMinor: row['total_in']! as int,
          outMinor: row['total_out']! as int,
        ),
    ];
  }

  Future<List<CategoryTotal>> expensesByCategory(
    DatabaseExecutor db, {
    required CalendarDate from,
    required CalendarDate to,
    required String currencyCode,
  }) async {
    final rows = await db.rawQuery(
      '''
      SELECT c.id, c.name, c.icon, c.color, SUM(t.amount_minor) AS total
      FROM transactions t
      JOIN accounts a ON a.id = t.account_id
      JOIN categories c ON c.id = t.category_id
      WHERE t.deleted_at IS NULL
        AND t.type = 'expense'
        AND t.transaction_date BETWEEN ? AND ?
        AND a.currency_code = ?
      GROUP BY c.id, c.name, c.icon, c.color
      ORDER BY total DESC, c.name
      ''',
      ['$from', '$to', currencyCode],
    );
    return [
      for (final row in rows)
        CategoryTotal(
          categoryId: row['id']! as String,
          name: row['name']! as String,
          icon: row['icon']! as String,
          color: row['color']! as String,
          amountMinor: row['total']! as int,
        ),
    ];
  }
}
