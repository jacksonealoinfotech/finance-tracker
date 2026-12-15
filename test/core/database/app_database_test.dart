import 'dart:io';

import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/database/database_migrations.dart';
import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide DatabaseException;

import 'test_database.dart';

void main() {
  late Directory folder;
  late String file;

  setUp(() {
    sqfliteFfiInit();
    folder = Directory.systemTemp.createTempSync('finance_db_test');
    file = path.join(folder.path, AppDatabase.fileName);
  });

  tearDown(() => folder.deleteSync(recursive: true));

  AppDatabase open({List<Migration> extraSteps = const []}) {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      databasePath: file,
      migrations: extraSteps.isEmpty
          ? const DatabaseMigrations()
          : DatabaseMigrations([...DatabaseMigrations.released, ...extraSteps]),
    );
    addTearDown(database.close);
    return database;
  }

  Future<void> insertAccount(DatabaseExecutor db) =>
      db.insert(Tables.accounts, {
        'id': 'a1',
        'name': 'Bank',
        'account_type': 'bank',
        'currency_code': 'INR',
        'created_at': 'now',
        'updated_at': 'now',
      });

  Future<void> insertTransaction(
    DatabaseExecutor db, {
    Object amount = 100,
    String accountId = 'a1',
    String categoryId = DefaultCategoryIds.food,
  }) => db.insert(Tables.transactions, {
    'id': 't1',
    'account_id': accountId,
    'category_id': categoryId,
    'type': 'expense',
    'amount_minor': amount,
    'description': 'Lunch',
    'transaction_date': '2026-01-10',
    'created_at': 'now',
    'updated_at': 'now',
  });

  test('creates the file, every table and turns foreign keys on', () async {
    final db = await open().connection;

    expect(File(file).existsSync(), isTrue);
    final tables = await db.query(
      'sqlite_master',
      where: "type = 'table' AND name NOT LIKE 'sqlite_%'",
    );
    expect(tables.map((t) => t['name']), unorderedEquals(Tables.all));
    expect(await db.getVersion(), _latest);
    expect(await db.rawQuery('PRAGMA foreign_keys'), [
      {'foreign_keys': 1},
    ]);
  });

  test('simultaneous callers share one connection', () async {
    final database = open();
    final connections = await Future.wait([
      database.connection,
      database.connection,
    ]);
    expect(connections.first, same(connections.last));
  });

  test('adds the default categories once', () async {
    final database = open();
    final db = await database.connection;
    await SeedData.insertDefaultCategories(db);
    await database.close();

    final reopened = await open().connection;
    final rows = await reopened.query(Tables.categories);
    expect(rows.where((r) => r['type'] == 'income'), hasLength(6));
    expect(rows.where((r) => r['type'] == 'expense'), hasLength(18));
    expect(rows.every((r) => r['is_default'] == 1), isTrue);
  });

  test('refuses decimal, zero and negative amounts', () async {
    final db = await open().connection;
    await insertAccount(db);

    for (final amount in <Object>[10.5, 0, -1, 'ten']) {
      await expectLater(
        insertTransaction(db, amount: amount),
        throwsA(isA<Exception>()),
        reason: '$amount',
      );
    }
    await insertTransaction(db, amount: 125050);
  });

  test(
    'refuses links to missing records and the wrong category type',
    () async {
      final db = await open().connection;
      await insertAccount(db);

      await expectLater(
        insertTransaction(db, accountId: 'missing'),
        throwsA(isA<Exception>()),
      );
      await expectLater(
        insertTransaction(db, categoryId: DefaultCategoryIds.salary),
        throwsA(isA<Exception>()),
      );
    },
  );

  test('a failed transaction saves nothing', () async {
    final database = open();
    await expectLater(
      database.transaction((txn) async {
        await insertAccount(txn);
        throw const FormatException();
      }),
      throwsFormatException,
    );
    final db = await database.connection;
    expect(await db.query(Tables.accounts), isEmpty);
  });

  test('wiping removes linked data and restores the categories', () async {
    final database = open();
    final db = await database.connection;
    await insertAccount(db);
    await insertTransaction(db);

    await database.wipeAllData();

    expect(await db.query(Tables.accounts), isEmpty);
    expect(await db.query(Tables.transactions), isEmpty);
    expect(await db.query(Tables.categories), hasLength(24));
  });

  group('opening problems', () {
    test('reports a damaged file, keeps it, and can try again', () async {
      File(file).writeAsStringSync('This is not a database. ' * 100);
      final database = open();

      await expectLater(
        database.initialize(),
        throwsA(
          isA<DatabaseException>().having(
            (e) => e.code,
            'code',
            DatabaseErrorCodes.openFailed,
          ),
        ),
      );
      expect(File(file).readAsStringSync(), startsWith('This is not'));

      File(file).deleteSync();
      await database.initialize();
    });

    test('can try again after failing at once', () async {
      // sqflite throws immediately on platforms that it does not support.
      final database = AppDatabase(factory: _BrokenFactory());
      for (var i = 0; i < 2; i++) {
        await expectLater(
          database.initialize(),
          throwsA(isA<DatabaseException>()),
        );
      }
      expect(_BrokenFactory.attempts, 2);
    });
  });

  group('migrations', () {
    test('upgrade keeps the data', () async {
      final old = open();
      final db = await old.connection;
      await insertAccount(db);
      await insertTransaction(db);
      await old.close();

      final upgraded = await open(
        extraSteps: [
          (db) => db.execute('ALTER TABLE accounts ADD COLUMN color TEXT'),
        ],
      ).connection;

      expect(await upgraded.getVersion(), _latest + 1);
      final account = (await upgraded.query(Tables.accounts)).single;
      expect(account, containsPair('name', 'Bank'));
      expect(account, contains('color'));
      expect(await upgraded.query(Tables.transactions), hasLength(1));
      expect(await upgraded.query(Tables.categories), hasLength(24));
    });

    test('version 2 keeps the schedules of version 1', () async {
      final old = AppDatabase(
        factory: databaseFactoryFfi,
        databasePath: file,
        migrations: DatabaseMigrations([DatabaseMigrations.released.first]),
      );
      final db = await old.connection;
      await insertAccount(db);
      await db.insert(Tables.recurringSchedules, {
        'id': 's1',
        'name': 'Rent',
        'schedule_type': 'expense',
        'schedule_category': 'rent',
        'amount_minor': 100,
        'account_id': 'a1',
        'frequency': 'monthly',
        'start_date': '2026-01-10',
        'created_at': 'now',
        'updated_at': 'now',
      });
      await old.close();

      final upgraded = await open().connection;
      final schedule = (await upgraded.query(Tables.recurringSchedules)).single;
      expect(schedule, containsPair('name', 'Rent'));
      expect(schedule, containsPair('interval_count', 1));
      expect(schedule, containsPair('installments_paid_before', 0));
      expect(schedule, containsPair('lender_name', null));
    });

    test('version 3 keeps the budgets of version 2', () async {
      final old = AppDatabase(
        factory: databaseFactoryFfi,
        databasePath: file,
        migrations: DatabaseMigrations(
          DatabaseMigrations.released.take(2).toList(),
        ),
      );
      await (await old.connection).insert(Tables.budgets, {
        'id': 'b1',
        'name': 'Food',
        'category_id': DefaultCategoryIds.food,
        'amount_minor': 100,
        'period': 'monthly',
        'start_date': '2026-01-01',
        'created_at': 'now',
        'updated_at': 'now',
      });
      await old.close();

      final upgraded = await open().connection;
      expect(await upgraded.query(Tables.budgets), hasLength(1));
      await upgraded.insert(Tables.budgetAlerts, {
        'id': 'x1',
        'budget_id': 'b1',
        'month_start_date': '2026-01-01',
        'level': 'near',
        'created_at': 'now',
      });
      await upgraded.delete(Tables.budgets);
      expect(await upgraded.query(Tables.budgetAlerts), isEmpty);
    });

    test('version 5 keeps the transactions of version 3', () async {
      final old = AppDatabase(
        factory: databaseFactoryFfi,
        databasePath: file,
        migrations: DatabaseMigrations(
          DatabaseMigrations.released.take(3).toList(),
        ),
      );
      const stamps = {'created_at': 'now', 'updated_at': 'now'};
      await old.transaction((txn) async {
        await txn.execute('PRAGMA defer_foreign_keys = ON');
        await insertAccount(txn);
        await txn.insert(Tables.accounts, {
          'id': 'a2',
          'name': 'Cash',
          'account_type': 'cash',
          'currency_code': 'INR',
          ...stamps,
        });
        await txn.insert(Tables.recurringSchedules, {
          'id': 's1',
          'name': 'Lunch',
          'schedule_type': 'expense',
          'schedule_category': 'other',
          'amount_minor': 100,
          'account_id': 'a1',
          'frequency': 'monthly',
          'start_date': '2026-01-10',
          ...stamps,
        });
        // Linked in both directions.
        await txn.insert(Tables.scheduledOccurrences, {
          'id': 'o1',
          'schedule_id': 's1',
          'occurrence_key': 's1:1',
          'scheduled_date': '2026-01-10',
          'expected_amount_minor': 100,
          'status': 'paid',
          'transaction_id': 't1',
          'confirmed_at': 'now',
          'actual_amount_minor': 100,
          'actual_transaction_date': '2026-01-10',
          ...stamps,
        });
        await insertTransaction(txn);
        await txn.update(Tables.transactions, {'schedule_occurrence_id': 'o1'});
        for (final (id, account, direction) in [
          ('t2', 'a1', 'out'),
          ('t3', 'a2', 'in'),
        ]) {
          await txn.insert(Tables.transactions, {
            'id': id,
            'account_id': account,
            'type': 'transfer',
            'amount_minor': 100,
            'description': 'Transfer',
            'transaction_date': '2026-01-10',
            'transfer_group_id': 'g1',
            'transfer_direction': direction,
            ...stamps,
          });
        }
      });
      final db = await old.connection;
      final before = await db.query(Tables.transactions, orderBy: 'id');
      Future<Set<Object?>> indexes(Database db) async => {
        for (final row in await db.query(
          'sqlite_master',
          where:
              "type = 'index' AND tbl_name = 'transactions' "
              "AND name NOT LIKE 'sqlite_%'",
        ))
          row['name'],
      };
      final oldIndexes = await indexes(db);
      await old.close();

      final upgraded = await open().connection;
      expect(await upgraded.query(Tables.transactions, orderBy: 'id'), [
        for (final row in before) {...row, 'member_id': null, 'debt_id': null},
      ]);
      expect(await upgraded.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      expect(await indexes(upgraded), containsAll(oldIndexes));
    });

    test('a failed upgrade leaves the old database as it was', () async {
      final old = open();
      await insertAccount(await old.connection);
      await old.close();

      await expectLater(
        open(
          extraSteps: [
            (db) async {
              await db.delete(Tables.accounts);
              await db.execute('NOT SQL');
            },
          ],
        ).initialize(),
        throwsA(isA<DatabaseException>()),
      );

      final db = await open().connection;
      expect(await db.getVersion(), _latest);
      expect(await db.query(Tables.accounts), hasLength(1));
    });

    test('an older app refuses a newer database', () async {
      final newer = open(extraSteps: [(db) async {}]);
      await newer.initialize();
      await newer.close();

      await expectLater(open().initialize(), throwsA(isA<DatabaseException>()));
      expect(File(file).existsSync(), isTrue);
    });

    // The recipe in lib/core/database/README.md.
    test('a table that others link to can be rebuilt', () async {
      final old = open();
      final db = await old.connection;
      await insertAccount(db);
      await insertTransaction(db);
      await old.close();

      final upgraded = await open(
        extraSteps: [
          (db) async {
            await db.execute('PRAGMA defer_foreign_keys = ON');
            await db.execute(
              'CREATE TEMP TABLE old_accounts AS SELECT * FROM accounts',
            );
            await db.execute('DROP TABLE accounts');
            // A real step would change the definition here.
            await db.execute(DatabaseSchemaV1.statements.first);
            await db.execute('INSERT INTO accounts SELECT * FROM old_accounts');
            await db.execute('DROP TABLE old_accounts');
          },
        ],
      ).connection;

      expect(await upgraded.query(Tables.accounts), hasLength(1));
      expect(await upgraded.query(Tables.transactions), hasLength(1));
      expect(await upgraded.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      await expectLater(
        upgraded.delete(Tables.accounts),
        throwsA(isA<Exception>()),
      );
    });
  });

  test('TestDatabase opens the released schema', () async {
    final db = await TestDatabase().database.connection;
    expect(await db.getVersion(), const DatabaseMigrations().latestVersion);
  });
}

final int _latest = const DatabaseMigrations().latestVersion;

class _BrokenFactory implements DatabaseFactory {
  static int attempts = 0;

  @override
  Future<String> getDatabasesPath() {
    attempts++;
    throw StateError('Not supported');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
