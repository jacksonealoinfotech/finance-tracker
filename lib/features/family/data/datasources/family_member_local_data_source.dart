import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/family/data/models/family_member_model.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

@lazySingleton
class FamilyMemberLocalDataSource extends LocalDataSource<FamilyMember> {
  const FamilyMemberLocalDataSource() : super(Tables.familyMembers);

  @override
  FamilyMember fromRow(Row row) => FamilyMemberModel.fromRow(row);

  Future<bool> isInUse(DatabaseExecutor db, String id) async {
    final rows = await db.rawQuery(
      '''
      SELECT EXISTS(SELECT 1 FROM transactions WHERE member_id = ?1)
        OR EXISTS(SELECT 1 FROM income_sources WHERE member_id = ?1)
        OR EXISTS(SELECT 1 FROM recurring_schedules WHERE member_id = ?1)
        OR EXISTS(SELECT 1 FROM debts WHERE member_id = ?1)
        AS in_use
      ''',
      [id],
    );
    return rows.first['in_use'] == 1;
  }

  /// Income and expenses by member id; the `null` key is the user. Leaves out
  /// those who have none.
  Future<Map<String?, ({int income, int expense})>> totals(
    DatabaseExecutor db, {
    required CalendarDate from,
    required CalendarDate to,
    required String currencyCode,
  }) async {
    final rows = await db.rawQuery(
      '''
      SELECT t.member_id,
        SUM(CASE t.type WHEN 'income' THEN t.amount_minor ELSE 0 END)
          AS income,
        SUM(CASE t.type WHEN 'expense' THEN t.amount_minor ELSE 0 END)
          AS expense
      FROM transactions t
      JOIN accounts a ON a.id = t.account_id
      WHERE t.deleted_at IS NULL
        AND t.type IN ('income', 'expense')
        AND t.transaction_date BETWEEN ? AND ?
        AND a.currency_code = ?
      GROUP BY t.member_id
      ''',
      ['$from', '$to', currencyCode],
    );
    return {
      for (final row in rows)
        row['member_id'] as String?: (
          income: row['income']! as int,
          expense: row['expense']! as int,
        ),
    };
  }
}
