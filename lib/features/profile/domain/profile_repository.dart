import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';

abstract interface class ProfileRepository {
  /// The saved profile, or `null` if setup has not been completed.
  UserProfile? getProfile();

  Future<Result<void>> saveProfile(UserProfile profile);
}
