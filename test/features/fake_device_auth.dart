import 'package:finanace_tracker/core/security/device_auth_service.dart';

/// A phone whose prompt gives the chosen answer.
class FakeDeviceAuth implements DeviceAuthService {
  bool isSetUp = true;
  DeviceAuthResult answer = DeviceAuthResult.success;

  /// For each prompt, whether the phone's screen lock was allowed.
  final List<bool> prompts = [];

  @override
  Future<bool> hasBiometrics() async => isSetUp;

  @override
  Future<DeviceAuthResult> authenticate({
    required String reason,
    bool allowScreenLock = false,
  }) async {
    prompts.add(allowScreenLock);
    return answer;
  }
}
