import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/security/domain/security_settings.dart';

enum PinCheck {
  correct,
  wrong,

  /// Too many wrong PINs. This one was not checked.
  blocked,

  /// The phone lost the stored PIN, so no PIN can be correct. This happens
  /// when the app data was moved to a new phone.
  unreadable,
}

/// The PIN is in the Keychain or Keystore, only as a hash. All settings are in
/// the database.
abstract interface class AppLockRepository {
  /// Emits after every saved change.
  Stream<void> get changes;

  Future<Result<SecuritySettings>> getSettings();

  /// Replaces the PIN and turns the lock on.
  Future<Result<void>> setPin(String pin);

  /// Checks [pin] and remembers wrong ones, also when the app is restarted.
  Future<Result<PinCheck>> checkPin(String pin);

  /// Deletes the PIN and turns the lock off.
  Future<Result<void>> turnOff();

  Future<Result<void>> saveSetting(String key, String value);
}
