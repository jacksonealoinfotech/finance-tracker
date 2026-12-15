import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: SettingsRepository)
class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._database, this._settings);

  final AppDatabase _database;
  final SettingsLocalDataSource _settings;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<Map<String, String>>> getSettings() =>
      databaseCall(() async => _settings.getAll(await _database.connection));

  @override
  Future<Result<String?>> getSetting(String key) => databaseCall(
    () async => (await _settings.getAll(await _database.connection))[key],
  );

  @override
  Future<Result<void>> saveSetting(String key, String value) => databaseCall(
    () => _database.transaction((txn) => _settings.save(txn, key, value)),
  );

  @override
  Future<Result<void>> removeSetting(String key) => databaseCall(
    () => _database.transaction((txn) => _settings.remove(txn, key)),
  );
}
