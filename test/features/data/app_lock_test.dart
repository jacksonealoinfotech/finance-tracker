import 'package:finanace_tracker/core/constants/storage_keys.dart';
import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/security/redacting_logger.dart';
import 'package:finanace_tracker/core/security/secure_storage_service.dart';
import 'package:finanace_tracker/features/backup/data/backup_local_data_source.dart';
import 'package:finanace_tracker/features/security/data/app_lock_repository_impl.dart';
import 'package:finanace_tracker/features/security/data/pin_hasher.dart';
import 'package:finanace_tracker/features/security/domain/app_lock_repository.dart';
import 'package:finanace_tracker/features/security/domain/pin_rules.dart';
import 'package:finanace_tracker/features/security/domain/security_settings.dart';
import 'package:finanace_tracker/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talker/talker.dart';

import '../../core/database/test_database.dart';

class _Secrets implements SecureStorageService {
  final Map<String, String> values = {};
  bool isBroken = false;

  @override
  Future<String?> read(String key) async {
    if (isBroken) throw PlatformException(code: 'broken');
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<void> deleteAll() async => values.clear();

  @override
  Future<bool> containsKey(String key) async => values.containsKey(key);
}

void main() {
  late TestDatabase db;
  late _Secrets secrets;
  late DateTime now;

  AppLockRepositoryImpl open() => AppLockRepositoryImpl(
    db.database,
    SettingsLocalDataSource(),
    secrets,
    const PinHasher(iterations: 2),
    RedactingLogger(Talker(settings: TalkerSettings(enabled: false))),
    now: () => now,
  );

  setUp(() {
    db = TestDatabase();
    secrets = _Secrets();
    now = DateTime(2026, 1, 10, 12);
  });

  test('PBKDF2 gives the published result', () {
    final key = PinHasher.pbkdf2('password', 'salt'.codeUnits, 4096);
    expect(
      key.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join(),
      'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
    );
  });

  test('the same PIN never gives the same hash', () async {
    const hasher = PinHasher(iterations: 2);
    final first = await hasher.hash('2580');
    expect(await hasher.hash('2580'), isNot(first));
    expect(await hasher.matches('2580', first), isTrue);
    expect(await hasher.matches('2581', first), isFalse);
  });

  test('easy PINs are recognized', () {
    for (final pin in ['0000', '7777', '1234', '4321', '6789']) {
      expect(PinRules.isTooEasy(pin), isTrue, reason: pin);
    }
    for (final pin in ['2580', '1357', '1123', '1212']) {
      expect(PinRules.isTooEasy(pin), isFalse, reason: pin);
    }
  });

  test('is off at first, with the app preview hidden', () async {
    expect(await open().getSettings().value, const SecuritySettings());
    expect(const SecuritySettings().hideInAppSwitcher, isTrue);
  });

  test('a PIN turns the lock on, and the database never holds it', () async {
    await open().setPin('2580').value;

    expect((await open().getSettings().value).isLockOn, isTrue);
    expect(await open().checkPin('2580').value, PinCheck.correct);
    expect(await open().checkPin('1111').value, PinCheck.wrong);
    expect(secrets.values[StorageKeys.appLockPin], isNot(contains('2580')));
    final settings = await db.settings.getSettings().value;
    expect(settings.values, isNot(contains('2580')));
    expect(settings.values, isNot(contains(secrets.values.values.single)));
  });

  test('a new PIN replaces the old one', () async {
    await open().setPin('2580').value;
    await open().setPin('1379').value;
    expect(await open().checkPin('2580').value, PinCheck.wrong);
    expect(await open().checkPin('1379').value, PinCheck.correct);
  });

  test('wrong PINs lead to longer waits, also after a restart', () async {
    await open().setPin('2580').value;
    for (var i = 0; i < PinRules.freeAttempts; i++) {
      expect(await open().checkPin('1111').value, PinCheck.wrong);
    }

    // Not even the correct PIN is checked now.
    expect(await open().checkPin('2580').value, PinCheck.blocked);
    now = now.add(const Duration(seconds: 31));
    expect(await open().checkPin('1111').value, PinCheck.wrong);
    now = now.add(const Duration(seconds: 31));
    expect(await open().checkPin('2580').value, PinCheck.blocked);
    now = now.add(const Duration(seconds: 30));
    expect(await open().checkPin('2580').value, PinCheck.correct);

    final settings = await open().getSettings().value;
    expect(settings.failedPins, 0);
    expect(settings.pinBlockedUntil, isNull);
  });

  test('setting the clock back never blocks for long', () {
    final settings = SecuritySettings(pinBlockedUntil: DateTime(2030));
    expect(settings.pinBlockedFor(now), PinRules.longestWait);
  });

  test('a lost or unreadable PIN opens nothing and counts nothing', () async {
    await open().setPin('2580').value;
    secrets.isBroken = true;
    expect(await open().checkPin('2580').value, PinCheck.unreadable);
    secrets
      ..isBroken = false
      ..values.clear();
    expect(await open().checkPin('2580').value, PinCheck.unreadable);

    final settings = await open().getSettings().value;
    expect(settings.isLockOn, isTrue);
    expect(settings.failedPins, 0);
  });

  test('turning off deletes the PIN and keeps the privacy settings', () async {
    final lock = open();
    await lock.setPin('2580').value;
    await lock.saveSetting(SettingKeys.biometricUnlock, 'true').value;
    await lock.saveSetting(SettingKeys.hideAmounts, 'true').value;
    await lock.turnOff().value;

    expect(secrets.values, isEmpty);
    expect(
      await lock.getSettings().value,
      const SecuritySettings(hideAmounts: true),
    );
  });

  test('backups hold no lock settings and restoring keeps them', () async {
    const backups = BackupLocalDataSource();
    final connection = await db.database.connection;
    await db.settings.saveSetting(SettingKeys.budgetAlerts, 'false').value;
    await open().saveSetting(SettingKeys.hideAmounts, 'true').value;
    final content = await backups.readContent(connection, connection);
    expect(content[Tables.appSettings]!.map((row) => row['setting_key']), [
      SettingKeys.budgetAlerts,
    ]);

    await db.settings.removeSetting(SettingKeys.budgetAlerts).value;
    await open().setPin('2580').value;
    await db.database.transaction(
      (txn) => backups.replaceContent(txn, content),
    );

    final settings = await db.settings.getSettings().value;
    expect(settings.security.isLockOn, isTrue);
    expect(settings.security.hideAmounts, isTrue);
    expect(settings[SettingKeys.budgetAlerts], 'false');
  });
}
