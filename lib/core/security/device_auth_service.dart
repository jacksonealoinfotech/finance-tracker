import 'package:local_auth/local_auth.dart';

enum DeviceAuthResult {
  success,

  /// The user closed the prompt or was not recognized.
  cancelled,

  /// The phone has no fingerprint, face or screen lock to check.
  notSetUp,

  /// Too many attempts. The phone wants its own screen lock first.
  lockedOut,
  failed,
}

/// Lets the phone check who is using it.
abstract interface class DeviceAuthService {
  /// Whether a fingerprint or face is set up on this phone.
  Future<bool> hasBiometrics();

  /// Asks for a fingerprint or face. With [allowScreenLock], the phone's own
  /// PIN, pattern or password works too.
  Future<DeviceAuthResult> authenticate({
    required String reason,
    bool allowScreenLock = false,
  });
}

final class DefaultDeviceAuthService implements DeviceAuthService {
  final _auth = LocalAuthentication();

  @override
  Future<bool> hasBiometrics() async {
    try {
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on Exception {
      return false;
    }
  }

  @override
  Future<DeviceAuthResult> authenticate({
    required String reason,
    bool allowScreenLock = false,
  }) async {
    try {
      final isConfirmed = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: !allowScreenLock,
      );
      return isConfirmed
          ? DeviceAuthResult.success
          : DeviceAuthResult.cancelled;
    } on LocalAuthException catch (error) {
      return switch (error.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout ||
        LocalAuthExceptionCode.userRequestedFallback ||
        LocalAuthExceptionCode.authInProgress => DeviceAuthResult.cancelled,
        LocalAuthExceptionCode.noCredentialsSet ||
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noBiometricHardware => DeviceAuthResult.notSetUp,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout => DeviceAuthResult.lockedOut,
        _ => DeviceAuthResult.failed,
      };
    } on Exception {
      return DeviceAuthResult.failed;
    }
  }
}
