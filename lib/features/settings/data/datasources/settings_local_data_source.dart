import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

@lazySingleton
class SettingsLocalDataSource {
  Future<Map<String, String>> getAll(DatabaseExecutor db) async {
    final rows = await db.query(Tables.appSettings);
    return {
      for (final row in rows)
        row['setting_key']! as String: row['setting_value']! as String,
    };
  }

  /// Call this inside a transaction, because it may need two statements.
  Future<void> save(DatabaseExecutor db, String key, String value) async {
    final values = {'setting_value': value, 'updated_at': utcTimestamp()};
    final changed = await db.update(
      Tables.appSettings,
      values,
      where: 'setting_key = ?',
      whereArgs: [key],
    );
    if (changed == 0) {
      await db.insert(Tables.appSettings, {
        ...values,
        'id': newId(),
        'setting_key': key,
      });
    }
  }

  Future<void> remove(DatabaseExecutor db, String key) =>
      db.delete(Tables.appSettings, where: 'setting_key = ?', whereArgs: [key]);
}
