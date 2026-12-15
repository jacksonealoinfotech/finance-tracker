import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/daos/items_dao.dart';
import 'package:finanace_tracker/core/services/storage/local_storage_service.dart';

@module
abstract class StorageModule {
  @preResolve
  @lazySingleton
  Future<SharedPreferences> get sharedPreferences =>
      SharedPreferences.getInstance();

  @lazySingleton
  AppDatabase get appDatabase => AppDatabase();

  @lazySingleton
  ItemsDao itemsDao(AppDatabase db) => db.itemsDao;

  @lazySingleton
  LocalStorageService localStorageService(SharedPreferences prefs) =>
      DefaultLocalStorageService(preferences: prefs);
}
