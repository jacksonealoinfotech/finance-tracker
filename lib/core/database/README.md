# Database

Local SQLite storage in `personal_finance.db`, through `sqflite`.

## How the layers fit together

```
Bloc -> Repository (interface in domain/) -> RepositoryImpl (data/) -> LocalDataSource -> AppDatabase
```

- **Blocs and screens** use only the repository interfaces, which return `Result<T>`.
- **Repository implementations** hold the rules and open database transactions.
- **Data sources** hold all SQL. They receive the connection or transaction to use, so several can take part in one transaction.
- **A remote API** can be added later behind the same interfaces, in `data/`.

| File | Purpose |
|---|---|
| `app_database.dart` | The only connection: open, transactions, wipe, close |
| `database_schema.dart` | Table names and the version 1 schema |
| `database_migrations.dart` | The ordered upgrade steps |
| `seed_data.dart` | Default categories, with fixed ids |
| `database_exceptions.dart` | Turns SQLite errors into app failures |
| `local_data_source.dart` | Shared insert, update, delete and find |

## Tables

| Table | Holds | Links to |
|---|---|---|
| `accounts` | Cash, bank accounts, cards | |
| `categories` | Income and expense categories, with optional parent | `categories` |
| `income_sources` | Employers, projects, clients | `accounts` |
| `transactions` | Money that actually moved | `accounts`, `categories`, `income_sources`, `scheduled_occurrences`, `family_members`, `debts` |
| `recurring_schedules` | Salary, EMI, rent, subscriptions | `accounts`, `categories`, `income_sources` |
| `scheduled_occurrences` | Each expected payment of a schedule | `recurring_schedules`, `transactions` |
| `budgets` | Spending limits; no category means all spending | `categories` |
| `budget_alerts` | Alerts that were given, so that each appears once a month | `budgets` |
| `savings_goals` | Goals and the amount saved so far | |
| `savings_contributions` | Money added to a goal | `savings_goals` |
| `family_members` | The people whose money the user manages | |
| `debts` | Borrowed money | `family_members` |
| `debt_payments` | Money paid back | `debts`, `transactions` |
| `app_settings` | Key and value pairs. `SettingKeys.onThisPhone` (app lock, privacy) stays out of backups. The PIN is not here, but in the Keychain or Keystore | |

## Rules

- **Money** is an integer number of paise: ₹1,250.50 is `125050`. Use `MoneyParser` for typed amounts. The tables reject decimals.
- **Days** (`*_date`) are `YYYY-MM-DD` without a time zone; use `CalendarDate`. **Moments** (`*_at`) are UTC.
- **Balances** are calculated from transactions, never stored. Scheduled payments do not count until the user confirms them.
- **A transfer** is two rows with the same `transfer_group_id`. Amounts are always positive, so `transfer_direction` (`out` or `in`) tells the sides apart. Transfers are not income or expenses.
- **Confirming an occurrence** creates its transaction and links both in one database transaction. Deleting that transaction makes the occurrence pending again.
- **Occurrences** are created a year ahead. A schedule with a number of installments, such as an EMI, gets all of them at once.
- **An occurrence key** is the schedule id plus its day, week, month or year, so running the generator twice never adds a duplicate.
- **Budget spending** is calculated from expenses, never stored. It counts accounts in the user's currency, and a category includes its subcategories. Each category has at most one active budget per period, which the repository checks.
- **Budget alerts** are deleted together with their budget. They are also forgotten when the spending drops below their level again.
- **A goal's saved amount** is the sum of its contributions. Contributions do not touch account balances or transactions.
- **A family member** can own transactions, income sources, schedules and debts through `member_id`. NULL means the user. Confirming an occurrence copies the member of its schedule.
- **What is left of a debt** is its amount minus its payments, never stored. Borrowing and paying back are transactions of type `debt` when an account is chosen; `transfer_direction` tells whether money came `in` or went `out`. They change balances, but are not income or expenses. Deleting such a payment or its transaction deletes both.
- **Transactions** are soft deleted through `deleted_at`. Other records that are in use can only be deactivated or cancelled.

| Version | Change |
|---|---|
| 1 | All tables |
| 2 | `recurring_schedules`: `lender_name`, `installments_paid_before` and `interval_count` |
| 3 | `budget_alerts` |
| 4 | `family_members`, and `member_id` in `transactions`, `income_sources` and `recurring_schedules` |
| 5 | `debts`, `debt_payments`, and transactions of type `debt` with a `debt_id` |

## Backups

`features/backup` saves all rows to a second SQLite file with the same tables, plus a `backup_info` table that marks it as a backup. Profile details, theme, date format and reminder settings are included; the language and the app lock are not. The file is not encrypted.

- **Restoring** never replaces `personal_finance.db`. A copy of the file is checked and upgraded by the normal migrations, then its rows replace the current ones in one transaction. If anything is wrong, nothing changes.
- **Undo:** the replaced data is kept in `before_restore.db`, in the private folder of the app, until the next restore, an undo or a wipe.
- **Released migrations** must stay in the app for good, because old backups need them too.

## Adding a migration

1. Write a new step in `database_migrations.dart`:

   ```dart
   static Future<void> _addAccountColor(DatabaseExecutor db) =>
       db.execute('ALTER TABLE accounts ADD COLUMN color TEXT');
   ```

2. Append it to `released`. The version number is the length of that list, so it goes up by itself.
3. Add any new table to `Tables.all`, so that `wipeAllData` clears it and backups include it.
4. Update the entity and model, and add a test that upgrades a database with data in it.

New installs run every step and existing installs run only the missing ones. All steps of an upgrade share one transaction, so a failure leaves the old data as it was.

**Never** edit, reorder or remove a released step, including `DatabaseSchemaV1`.

Old Android versions ship old SQLite versions. Avoid `RETURNING`, `ON CONFLICT DO UPDATE`, window functions, `RENAME COLUMN` and `DROP COLUMN`.

SQLite cannot change a `CHECK` or foreign key in place, so the table has to be rebuilt inside the step:

1. `PRAGMA defer_foreign_keys = ON` (`foreign_keys` cannot be switched off inside a transaction).
2. Copy the rows to a temporary table.
3. Drop the old table and create the new one **with the same name**, then its indexes.
4. Copy the rows back and drop the temporary table.

`test/core/database/app_database_test.dart` has a working example with linked rows.

## Platforms

`sqflite` supports Android, iOS and macOS. On web, Windows and Linux the app shows the startup error screen.
