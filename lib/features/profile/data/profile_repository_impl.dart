import 'package:finanace_tracker/core/constants/storage_keys.dart';
import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/services/storage/local_storage_service.dart';
import 'package:finanace_tracker/features/profile/data/user_profile_json.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ProfileRepository)
class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._storage, this._database);

  final LocalStorageService _storage;
  final AppDatabase _database;

  // Unreadable data counts as "no profile", so the user sees setup again.
  @override
  UserProfile? getProfile() =>
      UserProfileJson.decode(_storage.getString(StorageKeys.userProfile));

  @override
  Future<Result<void>> saveProfile(UserProfile profile) => safeCall(() async {
    final saved = await _storage.setString(
      StorageKeys.userProfile,
      UserProfileJson.encode(profile),
    );
    if (!saved) throw const CacheException();
    // Totals, budgets and alerts use the currency of the profile.
    _database.notifyChanged();
  });
}
