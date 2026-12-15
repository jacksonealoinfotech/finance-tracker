import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/security/device_auth_service.dart';
import 'package:finanace_tracker/core/security/security_service.dart';
import 'package:finanace_tracker/features/security/domain/app_lock_repository.dart';
import 'package:finanace_tracker/features/security/domain/pin_rules.dart';
import 'package:finanace_tracker/features/security/domain/security_settings.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

class AppLockState extends Equatable {
  const AppLockState({
    this.settings = const SecuritySettings(),
    this.isLocked = false,
  });

  final SecuritySettings settings;
  final bool isLocked;

  @override
  List<Object?> get props => [settings, isLocked];
}

/// Decides when the app is locked, and holds the privacy settings.
@lazySingleton
class AppLockCubit extends Cubit<AppLockState> {
  AppLockCubit(
    this._lock,
    this._deviceAuth,
    this._security, {
    @ignoreParam this.now = DateTime.now,
  }) : super(const AppLockState());

  final AppLockRepository _lock;
  final DeviceAuthService _deviceAuth;
  final SecurityService _security;
  final DateTime Function() now;

  StreamSubscription<void>? _changes;
  DateTime? _hiddenAt;

  /// Reads the settings and locks the app if the lock is on. Call this before
  /// the first screen.
  Future<Result<void>> start() async {
    final result = await _lock.getSettings();
    if (result case Success(data: final settings)) {
      emit(AppLockState(settings: settings, isLocked: settings.isLockOn));
      _changes ??= _lock.changes.listen((_) => unawaited(_reload()));
    }
    return result;
  }

  /// Keeps the last known settings when they cannot be read.
  Future<void> _reload() async {
    final result = await _lock.getSettings();
    if (isClosed) return;
    if (result case Success(data: final settings)) {
      emit(
        AppLockState(
          settings: settings,
          isLocked: state.isLocked && settings.isLockOn,
        ),
      );
    }
  }

  /// The app is no longer visible.
  void onHidden() {
    _hiddenAt ??= now();
    // Already now, so that nothing can be seen when it comes back.
    if (state.settings.lockDelay == LockDelay.immediately) _lockNow();
  }

  /// The app is visible again.
  void onResumed() {
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt == null) return;
    final away = now().difference(hiddenAt);
    // A negative time means that the clock was changed.
    if (away.isNegative || away >= state.settings.lockDelay.duration) {
      _lockNow();
    }
  }

  void _lockNow() {
    if (state.settings.isLockOn) {
      emit(AppLockState(settings: state.settings, isLocked: true));
    }
  }

  void _unlock() {
    _hiddenAt = null;
    emit(AppLockState(settings: state.settings));
  }

  /// How long no PIN is accepted after too many wrong ones.
  Duration get pinBlockedFor => state.settings.pinBlockedFor(now());

  /// Checks the PIN without unlocking the app.
  Future<Result<PinCheck>> checkPin(String pin) async {
    final result = await _lock.checkPin(pin);
    await _reload();
    return result;
  }

  Future<Result<PinCheck>> unlockWithPin(String pin) async {
    final result = await checkPin(pin);
    if (result case Success(data: PinCheck.correct)) _unlock();
    return result;
  }

  Future<DeviceAuthResult> unlockWithBiometrics() async {
    if (!state.settings.useBiometrics) return DeviceAuthResult.notSetUp;
    final result = await _deviceAuth.authenticate(
      reason: 'Unlock Finance Tracker',
    );
    if (result == DeviceAuthResult.success) _unlock();
    return result;
  }

  Future<bool> hasBiometrics() => _deviceAuth.hasBiometrics();

  Future<Result<void>> setPin(String pin) async {
    final result = await _lock.setPin(pin);
    await _reload();
    return result;
  }

  Future<Result<void>> turnOff() async {
    final result = await _lock.turnOff();
    await _reload();
    return result;
  }

  /// Turns the lock off after a check of the phone's own screen lock. Only for
  /// a PIN that the phone lost ([PinCheck.unreadable]): otherwise anybody who
  /// can open the phone could open the app.
  Future<Result<DeviceAuthResult>> replaceLostPin() async {
    final auth = await _deviceAuth.authenticate(
      reason: 'Confirm that this is your phone',
      allowScreenLock: true,
    );
    if (auth != DeviceAuthResult.success) return Result.success(auth);
    return (await turnOff()).map((_) => auth);
  }

  /// Turns fingerprint or face unlock on after it worked once.
  Future<Result<DeviceAuthResult>> turnOnBiometrics() async {
    final auth = await _deviceAuth.authenticate(
      reason: 'Confirm to unlock the app this way',
    );
    if (auth != DeviceAuthResult.success) return Result.success(auth);
    final saved = await saveSetting(SettingKeys.biometricUnlock, 'true');
    return saved.map((_) => auth);
  }

  Future<Result<void>> saveSetting(String key, String value) async {
    final result = await _lock.saveSetting(key, value);
    await _reload();
    return result;
  }

  /// For a forgotten PIN: deletes every record and the lock with them.
  Future<Result<void>> eraseEverything() async {
    final result = await safeCall(_security.wipeAll);
    await _reload();
    return result;
  }

  /// `null` when the attempts are not limited yet.
  static int? attemptsLeft(int failedPins) {
    final left = PinRules.freeAttempts - failedPins;
    return left > 0 ? left : null;
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }
}
