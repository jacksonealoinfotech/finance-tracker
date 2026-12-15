import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/features/security/domain/pin_rules.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';

/// How long the app may be in the background before it locks.
enum LockDelay {
  immediately(0, 'Immediately'),
  oneMinute(1, 'After 1 minute'),
  fiveMinutes(5, 'After 5 minutes'),
  fifteenMinutes(15, 'After 15 minutes');

  LockDelay(this.minutes, this.label);

  final int minutes;
  final String label;

  Duration get duration => Duration(minutes: minutes);
}

/// The app lock and privacy settings of this phone.
class SecuritySettings extends Equatable {
  const SecuritySettings({
    this.isLockOn = false,
    this.useBiometrics = false,
    this.lockDelay = LockDelay.immediately,
    this.hideInAppSwitcher = true,
    this.hideAmounts = false,
    this.hideNotificationDetails = false,
    this.failedPins = 0,
    this.pinBlockedUntil,
  });

  final bool isLockOn;
  final bool useBiometrics;
  final LockDelay lockDelay;
  final bool hideInAppSwitcher;
  final bool hideAmounts;
  final bool hideNotificationDetails;

  /// Wrong PINs since the last correct one.
  final int failedPins;
  final DateTime? pinBlockedUntil;

  /// How long no PIN is accepted. Never more than the longest wait, also when
  /// the clock was set back.
  Duration pinBlockedFor(DateTime now) {
    final wait = pinBlockedUntil?.difference(now) ?? Duration.zero;
    if (wait.isNegative) return Duration.zero;
    return wait > PinRules.longestWait ? PinRules.longestWait : wait;
  }

  @override
  List<Object?> get props => [
    isLockOn,
    useBiometrics,
    lockDelay,
    hideInAppSwitcher,
    hideAmounts,
    hideNotificationDetails,
    failedPins,
    pinBlockedUntil,
  ];
}

extension SecuritySettingsReader on Map<String, String> {
  SecuritySettings get security => SecuritySettings(
    isLockOn: this[SettingKeys.appLock] == 'true',
    useBiometrics: this[SettingKeys.biometricUnlock] == 'true',
    lockDelay: LockDelay.values.firstWhere(
      (delay) => '${delay.minutes}' == this[SettingKeys.lockDelay],
      orElse: () => LockDelay.immediately,
    ),
    hideInAppSwitcher: this[SettingKeys.hideInAppSwitcher] != 'false',
    hideAmounts: this[SettingKeys.hideAmounts] == 'true',
    hideNotificationDetails:
        this[SettingKeys.hideNotificationDetails] == 'true',
    failedPins: int.tryParse(this[SettingKeys.failedPins] ?? '') ?? 0,
    pinBlockedUntil: DateTime.tryParse(this[SettingKeys.pinBlockedUntil] ?? ''),
  );
}
