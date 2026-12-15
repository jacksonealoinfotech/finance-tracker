/// Table names.
abstract final class Tables {
  static const accounts = 'accounts';
  static const categories = 'categories';
  static const transactions = 'transactions';
  static const incomeSources = 'income_sources';
  static const recurringSchedules = 'recurring_schedules';
  static const scheduledOccurrences = 'scheduled_occurrences';
  static const budgets = 'budgets';
  static const budgetAlerts = 'budget_alerts';
  static const savingsGoals = 'savings_goals';
  static const savingsContributions = 'savings_contributions';
  static const familyMembers = 'family_members';
  static const debts = 'debts';
  static const debtPayments = 'debt_payments';
  static const appSettings = 'app_settings';

  static const List<String> all = [
    accounts,
    categories,
    transactions,
    incomeSources,
    recurringSchedules,
    scheduledOccurrences,
    budgetAlerts,
    budgets,
    savingsGoals,
    savingsContributions,
    familyMembers,
    debtPayments,
    debts,
    appSettings,
  ];
}

/// The schema of database version 1.
///
/// FROZEN once the app is released: installed apps never run it again, so a
/// change here would reach new users only. Add a migration instead; see
/// `lib/core/database/README.md`.
///
/// Conventions:
/// - `*_minor` is INTEGER paise/cents. `typeof` checks reject decimals, which
///   SQLite would otherwise store as REAL.
/// - `*_at` is a UTC timestamp, `*_date` is a local day (`YYYY-MM-DD`).
/// - Foreign keys use NO ACTION: a record that is in use cannot be deleted.
abstract final class DatabaseSchemaV1 {
  // Matches YYYY-MM-DD.
  static const _day = "GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]'";

  static const statements = [
    '''
    CREATE TABLE accounts (
      id TEXT NOT NULL PRIMARY KEY,
      name TEXT NOT NULL CHECK(length(trim(name)) > 0),
      account_type TEXT NOT NULL CHECK(
        account_type IN ('cash', 'bank', 'savings', 'credit_card', 'other')
      ),
      institution_name TEXT,
      account_number_last_four TEXT CHECK(
        account_number_last_four IS NULL
        OR account_number_last_four GLOB '[0-9][0-9][0-9][0-9]'
      ),
      opening_balance_minor INTEGER NOT NULL DEFAULT 0
        CHECK(typeof(opening_balance_minor) = 'integer'),
      currency_code TEXT NOT NULL
        CHECK(currency_code GLOB '[A-Z][A-Z][A-Z]'),
      is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    // UNIQUE(id, type) is the target of the composite keys that stop, for
    // example, an expense from using an income category.
    '''
    CREATE TABLE categories (
      id TEXT NOT NULL PRIMARY KEY,
      name TEXT NOT NULL COLLATE NOCASE CHECK(length(trim(name)) > 0),
      type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
      icon TEXT NOT NULL,
      color TEXT NOT NULL CHECK(
        color GLOB '[#][0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F]'
      ),
      parent_category_id TEXT CHECK(parent_category_id <> id),
      is_default INTEGER NOT NULL DEFAULT 0 CHECK(is_default IN (0, 1)),
      is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(id, type),
      FOREIGN KEY(parent_category_id, type) REFERENCES categories(id, type)
    )
    ''',
    '''
    CREATE TABLE income_sources (
      id TEXT NOT NULL PRIMARY KEY,
      name TEXT NOT NULL CHECK(length(trim(name)) > 0),
      source_type TEXT NOT NULL CHECK(
        source_type IN ('salary', 'project', 'freelance', 'business', 'other')
      ),
      description TEXT,
      is_recurring INTEGER NOT NULL DEFAULT 0 CHECK(is_recurring IN (0, 1)),
      default_amount_minor INTEGER CHECK(
        default_amount_minor IS NULL
        OR (typeof(default_amount_minor) = 'integer'
          AND default_amount_minor > 0)
      ),
      account_id TEXT REFERENCES accounts(id),
      is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE recurring_schedules (
      id TEXT NOT NULL PRIMARY KEY,
      name TEXT NOT NULL CHECK(length(trim(name)) > 0),
      schedule_type TEXT NOT NULL CHECK(schedule_type IN ('income', 'expense')),
      schedule_category TEXT NOT NULL CHECK(
        schedule_category IN
          ('salary', 'emi', 'rent', 'subscription', 'insurance', 'other')
      ),
      amount_minor INTEGER NOT NULL
        CHECK(typeof(amount_minor) = 'integer' AND amount_minor > 0),
      account_id TEXT NOT NULL REFERENCES accounts(id),
      category_id TEXT,
      income_source_id TEXT REFERENCES income_sources(id),
      frequency TEXT NOT NULL
        CHECK(frequency IN ('daily', 'weekly', 'monthly', 'yearly')),
      start_date TEXT NOT NULL CHECK(start_date $_day),
      end_date TEXT CHECK(
        end_date IS NULL OR (end_date $_day AND end_date >= start_date)
      ),
      due_day INTEGER,
      expected_start_day INTEGER
        CHECK(expected_start_day IS NULL OR expected_start_day BETWEEN 1 AND 31),
      expected_end_day INTEGER
        CHECK(expected_end_day IS NULL OR expected_end_day BETWEEN 1 AND 31),
      total_installments INTEGER
        CHECK(total_installments IS NULL OR total_installments > 0),
      reminder_days_before INTEGER NOT NULL DEFAULT 1
        CHECK(reminder_days_before >= 0),
      reminder_enabled INTEGER NOT NULL DEFAULT 1
        CHECK(reminder_enabled IN (0, 1)),
      is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
      notes TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY(category_id, schedule_type) REFERENCES categories(id, type),
      -- A weekday (1 = Monday) for weekly schedules, else a day of the month.
      CHECK(
        due_day IS NULL
        OR due_day BETWEEN 1 AND CASE frequency WHEN 'weekly' THEN 7 ELSE 31 END
      ),
      CHECK((expected_start_day IS NULL) = (expected_end_day IS NULL)),
      CHECK(expected_start_day IS NULL OR frequency = 'monthly'),
      CHECK(income_source_id IS NULL OR schedule_type = 'income'),
      CHECK(
        schedule_category = 'other'
        OR (schedule_category = 'salary') = (schedule_type = 'income')
      )
    )
    ''',
    '''
    CREATE TABLE scheduled_occurrences (
      id TEXT NOT NULL PRIMARY KEY,
      schedule_id TEXT NOT NULL REFERENCES recurring_schedules(id),
      occurrence_key TEXT NOT NULL UNIQUE,
      installment_number INTEGER
        CHECK(installment_number IS NULL OR installment_number > 0),
      scheduled_date TEXT NOT NULL CHECK(scheduled_date $_day),
      expected_amount_minor INTEGER NOT NULL CHECK(
        typeof(expected_amount_minor) = 'integer' AND expected_amount_minor > 0
      ),
      status TEXT NOT NULL DEFAULT 'pending' CHECK(
        status IN
          ('pending', 'confirmed', 'paid', 'skipped', 'overdue', 'cancelled')
      ),
      transaction_id TEXT UNIQUE REFERENCES transactions(id),
      confirmed_at TEXT,
      actual_amount_minor INTEGER CHECK(
        actual_amount_minor IS NULL
        OR (typeof(actual_amount_minor) = 'integer' AND actual_amount_minor > 0)
      ),
      actual_transaction_date TEXT CHECK(
        actual_transaction_date IS NULL OR actual_transaction_date $_day
      ),
      notes TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      -- Only confirmed or paid occurrences have a transaction.
      CHECK((status IN ('confirmed', 'paid')) = (transaction_id IS NOT NULL)),
      CHECK((transaction_id IS NULL) = (confirmed_at IS NULL)),
      CHECK((transaction_id IS NULL) = (actual_amount_minor IS NULL)),
      CHECK((transaction_id IS NULL) = (actual_transaction_date IS NULL))
    )
    ''',
    // A transfer is two rows with the same transfer_group_id: money out of one
    // account and into another. amount_minor is always positive, so
    // transfer_direction says which side a row is.
    '''
    CREATE TABLE transactions (
      id TEXT NOT NULL PRIMARY KEY,
      account_id TEXT NOT NULL REFERENCES accounts(id),
      category_id TEXT,
      type TEXT NOT NULL CHECK(type IN ('income', 'expense', 'transfer')),
      amount_minor INTEGER NOT NULL
        CHECK(typeof(amount_minor) = 'integer' AND amount_minor > 0),
      description TEXT NOT NULL,
      transaction_date TEXT NOT NULL CHECK(transaction_date $_day),
      transfer_group_id TEXT,
      transfer_direction TEXT CHECK(transfer_direction IN ('out', 'in')),
      income_source_id TEXT REFERENCES income_sources(id),
      schedule_occurrence_id TEXT REFERENCES scheduled_occurrences(id),
      notes TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      deleted_at TEXT,
      FOREIGN KEY(category_id, type) REFERENCES categories(id, type),
      CHECK((type = 'transfer') = (category_id IS NULL)),
      CHECK((type = 'transfer') = (transfer_group_id IS NOT NULL)),
      CHECK((type = 'transfer') = (transfer_direction IS NOT NULL)),
      CHECK(income_source_id IS NULL OR type = 'income'),
      CHECK(schedule_occurrence_id IS NULL OR type <> 'transfer')
    )
    ''',
    '''
    CREATE TABLE budgets (
      id TEXT NOT NULL PRIMARY KEY,
      name TEXT NOT NULL CHECK(length(trim(name)) > 0),
      category_id TEXT REFERENCES categories(id),
      amount_minor INTEGER NOT NULL
        CHECK(typeof(amount_minor) = 'integer' AND amount_minor > 0),
      period TEXT NOT NULL CHECK(period IN ('weekly', 'monthly', 'yearly')),
      start_date TEXT NOT NULL CHECK(start_date $_day),
      end_date TEXT CHECK(
        end_date IS NULL OR (end_date $_day AND end_date >= start_date)
      ),
      is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE savings_goals (
      id TEXT NOT NULL PRIMARY KEY,
      name TEXT NOT NULL CHECK(length(trim(name)) > 0),
      target_amount_minor INTEGER NOT NULL CHECK(
        typeof(target_amount_minor) = 'integer' AND target_amount_minor > 0
      ),
      current_amount_minor INTEGER NOT NULL DEFAULT 0 CHECK(
        typeof(current_amount_minor) = 'integer' AND current_amount_minor >= 0
      ),
      target_date TEXT CHECK(target_date IS NULL OR target_date $_day),
      description TEXT,
      status TEXT NOT NULL DEFAULT 'active'
        CHECK(status IN ('active', 'completed', 'cancelled')),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE savings_contributions (
      id TEXT NOT NULL PRIMARY KEY,
      goal_id TEXT NOT NULL REFERENCES savings_goals(id),
      amount_minor INTEGER NOT NULL
        CHECK(typeof(amount_minor) = 'integer' AND amount_minor > 0),
      contribution_date TEXT NOT NULL CHECK(contribution_date $_day),
      notes TEXT,
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE app_settings (
      id TEXT NOT NULL PRIMARY KEY,
      setting_key TEXT NOT NULL UNIQUE,
      setting_value TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',

    // Uniqueness that depends on other columns.
    '''
    CREATE UNIQUE INDEX idx_categories_root_name
      ON categories(type, name) WHERE parent_category_id IS NULL
    ''',
    '''
    CREATE UNIQUE INDEX idx_categories_child_name
      ON categories(parent_category_id, name)
      WHERE parent_category_id IS NOT NULL
    ''',
    // One live transaction per occurrence. A deleted one does not count, so
    // the occurrence can be confirmed again.
    '''
    CREATE UNIQUE INDEX idx_transactions_occurrence
      ON transactions(schedule_occurrence_id)
      WHERE schedule_occurrence_id IS NOT NULL AND deleted_at IS NULL
    ''',
    // One row per side, and never the same account on both sides.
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

    // Lookups.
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
    'CREATE INDEX idx_sources_account ON income_sources(account_id)',
    'CREATE INDEX idx_schedules_account ON recurring_schedules(account_id)',
    'CREATE INDEX idx_schedules_category ON recurring_schedules(category_id)',
    '''
    CREATE INDEX idx_schedules_source ON recurring_schedules(income_source_id)
    ''',
    '''
    CREATE INDEX idx_occurrences_schedule
      ON scheduled_occurrences(schedule_id, scheduled_date)
    ''',
    '''
    CREATE INDEX idx_occurrences_status
      ON scheduled_occurrences(status, scheduled_date)
    ''',
    'CREATE INDEX idx_budgets_category ON budgets(category_id)',
    '''
    CREATE INDEX idx_contributions_goal
      ON savings_contributions(goal_id, contribution_date)
    ''',
  ];
}
