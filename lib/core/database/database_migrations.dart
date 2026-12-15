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
    _createFamilyMembers,
    _createDebts,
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

  /// Version 4: whose income or expense something is. No member means that it
  /// belongs to the user.
  static Future<void> _createFamilyMembers(DatabaseExecutor db) async {
    // The relation has no list of allowed values: a longer list would need the
    // table to be rebuilt.
    await db.execute('''
      CREATE TABLE family_members (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL CHECK(length(trim(name)) > 0),
        relation TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
      ''');
    for (final table in [
      'transactions',
      'income_sources',
      'recurring_schedules',
    ]) {
      await db.execute(
        'ALTER TABLE $table '
        'ADD COLUMN member_id TEXT REFERENCES family_members(id)',
      );
    }
    // Version 5 creates the index of transactions, because it rebuilds them.
    await db.execute(
      'CREATE INDEX idx_sources_member ON income_sources(member_id)',
    );
    await db.execute(
      'CREATE INDEX idx_schedules_member ON recurring_schedules(member_id)',
    );
  }

  /// Version 5: borrowed money, and a type of transaction for it that is
  /// neither income nor an expense.
  static Future<void> _createDebts(DatabaseExecutor db) async {
    const day = "GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]'";
    await db.execute('''
      CREATE TABLE debts (
        id TEXT NOT NULL PRIMARY KEY,
        lender_name TEXT NOT NULL CHECK(length(trim(lender_name)) > 0),
        amount_minor INTEGER NOT NULL
          CHECK(typeof(amount_minor) = 'integer' AND amount_minor > 0),
        currency_code TEXT NOT NULL
          CHECK(currency_code GLOB '[A-Z][A-Z][A-Z]'),
        borrowed_date TEXT NOT NULL CHECK(borrowed_date $day),
        due_date TEXT CHECK(
          due_date IS NULL OR (due_date $day AND due_date >= borrowed_date)
        ),
        member_id TEXT REFERENCES family_members(id),
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
      ''');
    await db.execute('''
      CREATE TABLE debt_payments (
        id TEXT NOT NULL PRIMARY KEY,
        debt_id TEXT NOT NULL REFERENCES debts(id),
        amount_minor INTEGER NOT NULL
          CHECK(typeof(amount_minor) = 'integer' AND amount_minor > 0),
        payment_date TEXT NOT NULL CHECK(payment_date $day),
        transaction_id TEXT UNIQUE REFERENCES transactions(id),
        notes TEXT,
        created_at TEXT NOT NULL
      )
      ''');

    // SQLite cannot change a CHECK, so the table is rebuilt; see README.md.
    const columns =
        'id, account_id, category_id, type, amount_minor, description, '
        'transaction_date, transfer_group_id, transfer_direction, '
        'income_source_id, schedule_occurrence_id, member_id, notes, '
        'created_at, updated_at, deleted_at';
    await db.execute('PRAGMA defer_foreign_keys = ON');
    await db.execute(
      'CREATE TEMP TABLE old_transactions AS SELECT * FROM transactions',
    );
    await db.execute('DROP TABLE transactions');
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT NOT NULL PRIMARY KEY,
        account_id TEXT NOT NULL REFERENCES accounts(id),
        category_id TEXT,
        type TEXT NOT NULL
          CHECK(type IN ('income', 'expense', 'transfer', 'debt')),
        amount_minor INTEGER NOT NULL
          CHECK(typeof(amount_minor) = 'integer' AND amount_minor > 0),
        description TEXT NOT NULL,
        transaction_date TEXT NOT NULL CHECK(transaction_date $day),
        transfer_group_id TEXT,
        transfer_direction TEXT CHECK(transfer_direction IN ('out', 'in')),
        income_source_id TEXT REFERENCES income_sources(id),
        schedule_occurrence_id TEXT REFERENCES scheduled_occurrences(id),
        member_id TEXT REFERENCES family_members(id),
        debt_id TEXT REFERENCES debts(id),
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        FOREIGN KEY(category_id, type) REFERENCES categories(id, type),
        CHECK((type IN ('transfer', 'debt')) = (category_id IS NULL)),
        CHECK((type = 'transfer') = (transfer_group_id IS NOT NULL)),
        CHECK(
          (type IN ('transfer', 'debt')) = (transfer_direction IS NOT NULL)
        ),
        CHECK(income_source_id IS NULL OR type = 'income'),
        CHECK(
          schedule_occurrence_id IS NULL OR type IN ('income', 'expense')
        ),
        CHECK(member_id IS NULL OR type <> 'transfer'),
        -- A deleted one lets go of its debt.
        CHECK(debt_id IS NULL OR type = 'debt'),
        CHECK(type <> 'debt' OR debt_id IS NOT NULL OR deleted_at IS NOT NULL)
      )
      ''');
    await db.execute(
      'INSERT INTO transactions ($columns) '
      'SELECT $columns FROM old_transactions',
    );
    await db.execute('DROP TABLE old_transactions');

    for (final statement in const [
      '''
      CREATE UNIQUE INDEX idx_transactions_occurrence
        ON transactions(schedule_occurrence_id)
        WHERE schedule_occurrence_id IS NOT NULL AND deleted_at IS NULL
      ''',
      '''
      CREATE UNIQUE INDEX idx_transactions_transfer_side
        ON transactions(transfer_group_id, transfer_direction)
        WHERE transfer_group_id IS NOT NULL
      ''',
      '''
      CREATE UNIQUE INDEX idx_transactions_transfer_account
        ON transactions(transfer_group_id, account_id)
        WHERE transfer_group_id IS NOT NULL
      ''',
      '''
      CREATE INDEX idx_transactions_date
        ON transactions(transaction_date, created_at)
      ''',
      '''
      CREATE INDEX idx_transactions_account
        ON transactions(account_id, transaction_date)
      ''',
      '''
      CREATE INDEX idx_transactions_category
        ON transactions(category_id, transaction_date)
      ''',
      'CREATE INDEX idx_transactions_source ON transactions(income_source_id)',
      '''
      CREATE INDEX idx_transactions_member
        ON transactions(member_id, transaction_date)
      ''',
      'CREATE INDEX idx_transactions_debt ON transactions(debt_id)',
      'CREATE INDEX idx_debts_member ON debts(member_id)',
      '''
      CREATE INDEX idx_debt_payments_debt
        ON debt_payments(debt_id, payment_date)
      ''',
    ]) {
      await db.execute(statement);
    }
  }
}
