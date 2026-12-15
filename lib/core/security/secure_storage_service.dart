import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small secrets, encrypted by the iOS Keychain or the Android Keystore.
abstract interface class SecureStorageService {
  /// Reads a sensitive string by [key].
  Future<String?> read(String key);

  /// Writes a sensitive string by [key].
  Future<void> write(String key, String value);

  /// Deletes a key from secure storage.
  Future<void> delete(String key);

  /// Clears all keys in secure storage.
  Future<void> deleteAll();

  /// Checks if a key exists.
  Future<bool> containsKey(String key);
}

/// Production implementation of [SecureStorageService].
final class DefaultSecureStorageService implements SecureStorageService {
  static const _storage = FlutterSecureStorage(
    // Fail instead of silently deleting what cannot be read: without its PIN,
    // the app lock would have nothing to check.
    aOptions: AndroidOptions(resetOnError: false),
    // Never in iCloud or on another device.
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();

  @override
  Future<bool> containsKey(String key) => _storage.containsKey(key: key);
}
