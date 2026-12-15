import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_migrations.dart';
import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/features/backup/data/backup_folders.dart';
import 'package:finanace_tracker/features/backup/data/backup_local_data_source.dart';
import 'package:finanace_tracker/features/backup/data/backup_repository_impl.dart';
import 'package:finanace_tracker/features/backup/domain/backup_repository.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';
import 'package:finanace_tracker/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/database/test_database.dart';

class _Folders implements BackupFolders {
  _Folders(Directory root)
    : _temporary = Directory(path.join(root.path, 'tmp'))..createSync(),
      _permanent = Directory(path.join(root.path, 'files'));

  final Directory _temporary;
  final Directory _permanent;

  @override
  Future<Directory> get temporary async => _temporary;

  @override
  Future<Directory> get permanent async => _permanent;
}

class _Profiles implements ProfileRepository {
  UserProfile? profile = const UserProfile(
    name: 'Ravi',
    currency: AppCurrency.inr,
    occupation: Occupation.employee,
  );

  @override
  UserProfile? getProfile() => profile;

  @override
  Future<Result<void>> saveProfile(UserProfile profile) async {
    this.profile = profile;
    return const Result.success(null);
  }
}

typedef _Content = Map<String, List<Map<String, Object?>>>;

void main() {
  late Directory root;
  late _Folders folders;
  late _Profiles profiles;
  late TestDatabase db;
  late BackupRepositoryImpl backups;

  BackupRepositoryImpl repositoryFor(AppDatabase database) =>
      BackupRepositoryImpl(
        database,
        const BackupLocalDataSource(),
        SettingsLocalDataSource(),
        profiles,
        folders,
      );

  setUp(() {
    root = Directory.systemTemp.createTempSync('backup_test');
    folders = _Folders(root);
    addTearDown(() {
      // No backup, not even a failed one, may stay in the temporary folder.
      expect(folders._temporary.listSync(), isEmpty);
      root.deleteSync(recursive: true);
    });
    profiles = _Profiles();
    db = TestDatabase();
    backups = repositoryFor(db.database);
  });

  Future<_Content> contentOf(AppDatabase database) async {
    final connection = await database.connection;
    return {
      for (final table in Tables.all)
        table: await connection.query(table, orderBy: 'id'),
    };
  }

  _Content withoutSettings(_Content content) =>
      {...content}..remove(Tables.appSettings);

  List<String> undoFiles() => [
    for (final file in folders._permanent.listSync()) path.basename(file.path),
  ];

  /// One row or more in every table, with links in both directions.
  Future<void> fill() => db.database.transaction((txn) async {
    const stamps = {'created_at': 'now', 'updated_at': 'now'};
    await txn.execute('PRAGMA defer_foreign_keys = ON');
    await txn.insert(Tables.accounts, {
      'id': 'a1',
      'name': "Asha's ₹ bank",
      'account_type': 'bank',
      'currency_code': 'INR',
      ...stamps,
    });
    await txn.insert(Tables.accounts, {
      'id': 'a2',
      'name': 'Cash',
      'account_type': 'cash',
      'currency_code': 'INR',
      ...stamps,
    });
    await txn.insert(Tables.incomeSources, {
      'id': 'i1',
      'name': 'Job',
      'source_type': 'salary',
      ...stamps,
    });
    await txn.insert(Tables.recurringSchedules, {
      'id': 's1',
      'name': 'Rent',
      'schedule_type': 'expense',
      'schedule_category': 'rent',
      'amount_minor': 100,
      'account_id': 'a1',
      'frequency': 'monthly',
      'start_date': '2026-01-10',
      ...stamps,
    });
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
    const transaction = {
      'amount_minor': 100,
      'description': 'Entry',
      'transaction_date': '2026-01-10',
      ...stamps,
    };
    await txn.insert(Tables.transactions, {
      ...transaction,
      'id': 't1',
      'account_id': 'a1',
      'type': 'expense',
      'category_id': DefaultCategoryIds.rent,
      'schedule_occurrence_id': 'o1',
    });
    await txn.insert(Tables.transactions, {
      ...transaction,
      'id': 't2',
      'account_id': 'a1',
      'type': 'expense',
      'category_id': DefaultCategoryIds.food,
      'deleted_at': 'now',
    });
    for (final (id, account, direction) in [
      ('t3', 'a1', 'out'),
      ('t4', 'a2', 'in'),
    ]) {
      await txn.insert(Tables.transactions, {
        ...transaction,
        'id': id,
        'account_id': account,
        'type': 'transfer',
        'transfer_group_id': 'g1',
        'transfer_direction': direction,
      });
    }
    await txn.insert(Tables.familyMembers, {
      'id': 'm1',
      'name': 'Mom',
      'relation': 'mother',
      ...stamps,
    });
    await txn.insert(Tables.debts, {
      'id': 'd1',
      'lender_name': 'Ravi',
      'amount_minor': 500,
      'currency_code': 'INR',
      'borrowed_date': '2026-01-01',
      'member_id': 'm1',
      ...stamps,
    });
    await txn.insert(Tables.transactions, {
      ...transaction,
      'id': 't5',
      'account_id': 'a1',
      'type': 'debt',
      'transfer_direction': 'out',
      'debt_id': 'd1',
      'member_id': 'm1',
    });
    await txn.insert(Tables.debtPayments, {
      'id': 'q1',
      'debt_id': 'd1',
      'amount_minor': 100,
      'payment_date': '2026-01-10',
      'transaction_id': 't5',
      'created_at': 'now',
    });
    await txn.insert(Tables.budgets, {
      'id': 'b1',
      'name': 'Food',
      'category_id': DefaultCategoryIds.food,
      'amount_minor': 100,
      'period': 'monthly',
      'start_date': '2026-01-01',
      ...stamps,
    });
    await txn.insert(Tables.budgetAlerts, {
      'id': 'x1',
      'budget_id': 'b1',
      'month_start_date': '2026-01-01',
      'level': 'near',
      'created_at': 'now',
    });
    await txn.insert(Tables.savingsGoals, {
      'id': 'g1',
      'name': 'Bike',
      'target_amount_minor': 1000,
      ...stamps,
    });
    await txn.insert(Tables.savingsContributions, {
      'id': 'c1',
      'goal_id': 'g1',
      'amount_minor': 100,
      'contribution_date': '2026-01-10',
      'created_at': 'now',
    });
    await txn.insert(Tables.appSettings, {
      'id': 'p1',
      'setting_key': 'budget_alerts',
      'setting_value': 'false',
      'updated_at': 'now',
    });
  });

  /// A real backup that [change] has altered.
  Future<Uint8List> changedBackup(
    Future<void> Function(Database db) change,
  ) async {
    final backup = await backups.createBackup().value;
    final file = File(path.join(root.path, 'changed.db'))
      ..writeAsBytesSync(backup.bytes);
    final connection = await databaseFactoryFfi.openDatabase(file.path);
    await change(connection);
    await connection.close();
    return file.readAsBytesSync();
  }

  Future<void> expectRefused(Uint8List bytes, String code) async {
    final before = await contentOf(db.database);
    expect((await backups.inspect(bytes).failure).code, code);
    expect((await backups.restore(bytes).failure).code, code);
    expect(await contentOf(db.database), before);
    expect((await backups.getStatus().value).undoDate, isNull);
    // The database still works.
    await db.addAccount(name: 'After');
  }

  test('restores every table on another phone', () async {
    await fill();
    final original = await contentOf(db.database);
    for (final MapEntry(key: table, value: rows) in original.entries) {
      expect(rows, isNotEmpty, reason: 'fill() must cover $table');
    }
    final backup = await backups.createBackup().value;
    expect(backup.name, matches(r'^finance_backup_\d{4}-\d\d-\d\d_\d{4}\.db$'));
    expect(await contentOf(db.database), original);

    final summary = await backups.inspect(backup.bytes).value;
    expect(summary.accountCount, 2);
    expect(summary.transactionCount, 3);
    expect(summary.createdAt, backup.createdAt.toUtc());

    final ravi = profiles.profile;
    profiles.profile = null;
    final newPhone = TestDatabase(path: path.join(root.path, 'new.db'));
    final restored = await repositoryFor(newPhone.database)
        .restore(backup.bytes)
        .value;
    expect(restored, ravi);
    final content = await contentOf(newPhone.database);
    expect(withoutSettings(content), withoutSettings(original));
    final settings = await newPhone.settings.getSettings().value;
    expect(settings['budget_alerts'], 'false');
    // Nothing was replaced, so there is nothing to undo.
    final status = await repositoryFor(newPhone.database).getStatus().value;
    expect(status.undoDate, isNull);
    expect(status.lastBackupAt, summary.createdAt);
  });

  test('restores more rows than fit in one batch', () async {
    final account = await db.addAccount();
    await db.database.transaction((txn) async {
      for (var i = 0; i < 1201; i++) {
        await txn.insert(Tables.transactions, {
          'id': 't$i',
          'account_id': account,
          'category_id': DefaultCategoryIds.food,
          'type': 'expense',
          'amount_minor': 100,
          'description': 'Lunch',
          'transaction_date': '2026-01-10',
          'created_at': 'now',
          'updated_at': 'now',
        });
      }
    });
    final backup = await backups.createBackup().value;
    await db.database.wipeAllData();
    await backups.restore(backup.bytes).value;
    expect(await db.count(Tables.transactions), 1201);
    expect(await db.balance(account), -120100);
  });

  test('a restore can be undone once', () async {
    await fill();
    final backup = await backups.createBackup().value;
    await db.addAccount(name: 'Added later');
    final later = await contentOf(db.database);
    profiles.profile = const UserProfile(
      name: 'Ravi K',
      currency: AppCurrency.inr,
      occupation: Occupation.student,
    );

    expect((await backups.restore(backup.bytes).value)?.name, 'Ravi');
    expect(await db.count(Tables.accounts), 2);
    expect((await backups.getStatus().value).undoDate, isNotNull);
    expect(undoFiles(), ['before_restore.db']);

    expect((await backups.undoRestore().value)?.name, 'Ravi K');
    expect(await contentOf(db.database), later);
    expect((await backups.getStatus().value).undoDate, isNull);
    await backups.undoRestore().failure;
  });

  test('a failed restore keeps the undo copy of the earlier one', () async {
    await db.addAccount(name: 'First');
    final backup = await backups.createBackup().value;
    await db.addAccount(name: 'Second');
    await backups.restore(backup.bytes).value;

    await backups.restore(utf8.encode('nonsense')).failure;
    await backups.undoRestore().value;
    expect(await db.count(Tables.accounts), 2);
  });

  test('remembers the backup only after it was saved', () async {
    final backup = await backups.createBackup().value;
    expect((await backups.getStatus().value).lastBackupAt, isNull);
    await backups.markSaved(backup).value;
    expect(
      (await backups.getStatus().value).lastBackupAt,
      backup.createdAt.toUtc(),
    );
  });

  test('lock settings in a backup file are ignored', () async {
    await db.settings.saveSetting(SettingKeys.hideAmounts, 'true').value;
    final clean = await backups.createBackup().value;

    // A changed file, because the app never writes these.
    final file = File(path.join(root.path, 'changed.db'))
      ..writeAsBytesSync(clean.bytes);
    final changed = await databaseFactoryFfi.openDatabase(file.path);
    expect(
      await changed.query(
        Tables.appSettings,
        where: 'setting_key = ?',
        whereArgs: [SettingKeys.hideAmounts],
      ),
      isEmpty,
    );
    for (final (key, value) in [
      (SettingKeys.hideAmounts, 'false'),
      (SettingKeys.appLock, 'true'),
    ]) {
      await changed.insert(Tables.appSettings, {
        'id': key,
        'setting_key': key,
        'setting_value': value,
        'updated_at': 'now',
      });
    }
    await changed.close();

    await backups.restore(file.readAsBytesSync()).value;
    final settings = await db.settings.getSettings().value;
    expect(settings[SettingKeys.hideAmounts], 'true');
    expect(settings[SettingKeys.appLock], isNull);
  });

  test('upgrades a backup from version 1 of the database', () async {
    final old = AppDatabase(
      factory: databaseFactoryFfi,
      databasePath: path.join(root.path, 'old.db'),
      migrations: DatabaseMigrations([DatabaseMigrations.released.first]),
    );
    await old.transaction((txn) async {
      await txn.insert(Tables.accounts, {
        'id': 'a1',
        'name': 'Old bank',
        'account_type': 'bank',
        'currency_code': 'INR',
        'created_at': 'now',
        'updated_at': 'now',
      });
      await txn.insert(Tables.recurringSchedules, {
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
      // The format of released backups; it must stay readable.
      await txn.execute(
        'CREATE TABLE backup_info '
        '(marker TEXT NOT NULL, created_at TEXT NOT NULL, profile TEXT)',
      );
      await txn.insert('backup_info', {
        'marker': 'personal-finance-backup',
        'created_at': '2026-01-01T10:00:00.000Z',
        'profile': '{"name":"Ravi","currency":"inr","occupation":"employee"}',
      });
    });
    await old.close();

    final bytes = File(path.join(root.path, 'old.db')).readAsBytesSync();
    expect(await backups.restore(bytes).value, profiles.profile);
    final connection = await db.database.connection;
    final schedule = (await connection.query(Tables.recurringSchedules)).single;
    expect(schedule, containsPair('interval_count', 1));
  });

  group('refuses and changes nothing for', () {
    setUp(() => db.addAccount(name: 'Precious'));

    test('a file of another kind', () async {
      await expectRefused(
        utf8.encode('Just some text'),
        BackupErrorCodes.notABackup,
      );
      await expectRefused(Uint8List(0), BackupErrorCodes.notABackup);
    });

    test('a database of another app', () async {
      await expectRefused(
        await changedBackup((db) => db.execute('DROP TABLE backup_info')),
        BackupErrorCodes.notABackup,
      );
    });

    test('a backup from a newer app', () async {
      await expectRefused(
        await changedBackup((db) => db.setVersion(99)),
        BackupErrorCodes.newerVersion,
      );
    });

    test('an incomplete or overwritten file', () async {
      final bytes = (await backups.createBackup().value).bytes;
      await expectRefused(
        Uint8List.sublistView(bytes, 0, bytes.length ~/ 2),
        BackupErrorCodes.damaged,
      );
      final overwritten = Uint8List.fromList(bytes)
        ..fillRange(4096, bytes.length, 0x5a);
      await expectRefused(overwritten, BackupErrorCodes.damaged);
    });

    test('a missing table', () async {
      await expectRefused(
        await changedBackup((db) => db.execute('DROP TABLE budget_alerts')),
        BackupErrorCodes.damaged,
      );
    });

    test('records that refer to missing ones', () async {
      await expectRefused(
        await changedBackup(
          (db) => db.insert(Tables.savingsContributions, {
            'id': 'c1',
            'goal_id': 'missing',
            'amount_minor': 100,
            'contribution_date': '2026-01-10',
            'created_at': 'now',
          }),
        ),
        BackupErrorCodes.damaged,
      );
    });

    // Passes every check of the file; only the app's own table refuses it.
    test('values that the app does not allow', () async {
      final bytes = await changedBackup((db) async {
        await db.execute('PRAGMA ignore_check_constraints = ON');
        await db.execute('DROP TABLE app_settings');
        await db.execute(
          'CREATE TABLE app_settings '
          '(id TEXT, setting_key TEXT, setting_value TEXT, updated_at TEXT)',
        );
        await db.insert(Tables.appSettings, {'id': 'p1'});
      });
      final before = await contentOf(db.database);
      await backups.restore(bytes).failure;
      expect(await contentOf(db.database), before);
      expect(undoFiles(), isEmpty);
      await db.addAccount(name: 'After');
    });
  });
}
