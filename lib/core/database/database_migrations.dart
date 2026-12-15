import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:sqflite/sqflite.dart';

/// One step that moves the database up by a single version.
typedef Migration = Future<void> Function(DatabaseExecutor db);

/// Runs the steps that a database still needs.
///
/// A new install runs every step and an existing one runs only the missing
/// steps, so both end up with the same schema. sqflite wraps the whole run in
/// one transaction: if a step fails, the old database stays untouched.
class DatabaseMigrations {
  const DatabaseMigrations([this._steps = released]);

  /// The step at index 0 creates version 1, index 1 upgrades to version 2, and
  /// so on. Only append to this list; never edit or reorder released steps.
  static const List<Migration> released = [
    _createVersion1,
    _addScheduleDetails,
    _createBudgetAlerts,
  ];

  final List<Migration> _steps;

  int get latestVersion => _steps.length;

  Future<void> onCreate(Database db, int version) => _run(db, 0, version);

  Future<void> onUpgrade(Database db, int oldVersion, int newVersion) =>
      _run(db, oldVersion, newVersion);

  /// An older app cannot read a newer database. Refusing to open it keeps the
  /// data safe until the app is updated.
  Future<void> onDowngrade(Database db, int oldVersion, int newVersion) =>
      throw StateError(
        'Database version $oldVersion is newer than this app ($newVersion).',
      );

  Future<void> _run(DatabaseExecutor db, int from, int to) async {
    for (final step in _steps.sublist(from, to)) {
      await step(db);
    }
  }

  static Future<void> _createVersion1(DatabaseExecutor db) async {
    for (final statement in DatabaseSchemaV1.statements) {
      await db.execute(statement);
    }
    await SeedData.insertDefaultCategories(db);
  }

  /// Version 2: the lender and earlier installments of a loan, and payments
  /// that repeat every few months.
  static Future<void> _addScheduleDetails(DatabaseExecutor db) async {
    const table = 'ALTER TABLE recurring_schedules ADD COLUMN';
    await db.execute('$table lender_name TEXT');
    await db.execute('''
      $table installments_paid_before INTEGER NOT NULL DEFAULT 0
        CHECK(installments_paid_before >= 0)
      ''');
    await db.execute('''
      $table interval_count INTEGER NOT NULL DEFAULT 1
        CHECK(interval_count > 0)
      ''');
  }

  /// Version 3: which budget alerts were given, so that each appears once.
  static Future<void> _createBudgetAlerts(DatabaseExecutor db) => db.execute('''
    CREATE TABLE budget_alerts (
      id TEXT NOT NULL PRIMARY KEY,
      budget_id TEXT NOT NULL REFERENCES budgets(id) ON DELETE CASCADE,
      month_start_date TEXT NOT NULL
        CHECK(month_start_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-01'),
      level TEXT NOT NULL CHECK(level IN ('near', 'over')),
      created_at TEXT NOT NULL,
      UNIQUE(budget_id, month_start_date, level)
    )
    ''');
}
