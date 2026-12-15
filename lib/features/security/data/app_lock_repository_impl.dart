import 'package:finanace_tracker/core/constants/storage_keys.dart';
import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/security/redacting_logger.dart';
import 'package:finanace_tracker/core/security/secure_storage_service.dart';
import 'package:finanace_tracker/features/security/data/pin_hasher.dart';
import 'package:finanace_tracker/features/security/domain/app_lock_repository.dart';
import 'package:finanace_tracker/features/security/domain/pin_rules.dart';
import 'package:finanace_tracker/features/security/domain/security_settings.dart';
import 'package:finanace_tracker/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

@LazySingleton(as: AppLockRepository)
class AppLockRepositoryImpl implements AppLockRepository {
  AppLockRepositoryImpl(
    this._database,
    this._settings,
    this._secrets,
    this._hasher,
    this._logger, {
    @ignoreParam this.now = DateTime.now,
  });

  final AppDatabase _database;
  final SettingsLocalDataSource _settings;
  final SecureStorageService _secrets;
  final PinHasher _hasher;
  final RedactingLogger _logger;
  final DateTime Function() now;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<SecuritySettings>> getSettings() => databaseCall(_read);

  Future<SecuritySettings> _read() async =>
      (await _settings.getAll(await _database.connection)).security;

  @override
  Future<Result<void>> setPin(String pin) => databaseCall(() async {
    // The PIN first: a lock without one could not be opened.
    await _secrets.write(StorageKeys.appLockPin, await _hasher.hash(pin));
    await _database.transaction((txn) async {
      await _settings.save(txn, SettingKeys.appLock, 'true');
      await _forgetFailedPins(txn);
    });
  });

  @override
  Future<Result<PinCheck>> checkPin(String pin) => databaseCall(() async {
    final settings = await _read();
    if (settings.pinBlockedFor(now()) > Duration.zero) {
      return PinCheck.blocked;
    }

    final bool isCorrect;
    try {
      final stored = await _secrets.read(StorageKeys.appLockPin);
      if (stored == null) return PinCheck.unreadable;
      isCorrect = await _hasher.matches(pin, stored);
    } on Exception catch (error, stackTrace) {
      _logger.error('Could not read the PIN', error, stackTrace);
      return PinCheck.unreadable;
    }

    if (isCorrect) {
      if (settings.failedPins > 0) {
        await _database.transaction(_forgetFailedPins);
      }
      return PinCheck.correct;
    }

    final failedPins = settings.failedPins + 1;
    await _database.transaction((txn) async {
      await _settings.save(txn, SettingKeys.failedPins, '$failedPins');
      if (PinRules.waitAfter(failedPins) case final wait?) {
        await _settings.save(
          txn,
          SettingKeys.pinBlockedUntil,
          now().add(wait).toUtc().toIso8601String(),
        );
      }
    });
    return PinCheck.wrong;
  });

  @override
  Future<Result<void>> turnOff() => databaseCall(() async {
    await _database.transaction((txn) async {
      await _settings.remove(txn, SettingKeys.appLock);
      await _settings.remove(txn, SettingKeys.biometricUnlock);
      await _forgetFailedPins(txn);
    });
    try {
      await _secrets.delete(StorageKeys.appLockPin);
    } on Exception catch (error, stackTrace) {
      // The lock is off and the next PIN replaces this one.
      _logger.error('Could not delete the PIN', error, stackTrace);
    }
  });

  @override
  Future<Result<void>> saveSetting(String key, String value) => databaseCall(
    () => _database.transaction((txn) => _settings.save(txn, key, value)),
  );

  Future<void> _forgetFailedPins(Transaction txn) async {
    await _settings.remove(txn, SettingKeys.failedPins);
    await _settings.remove(txn, SettingKeys.pinBlockedUntil);
  }
}
