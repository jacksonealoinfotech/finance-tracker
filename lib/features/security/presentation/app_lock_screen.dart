import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/security/device_auth_service.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/security/domain/security_settings.dart';
import 'package:finanace_tracker/features/security/presentation/bloc/app_lock_cubit.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Settings for the PIN, fingerprint or face unlock, and privacy.
class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  late final AppLockCubit _lock = context.read<AppLockCubit>();
  late final AppLifecycleListener _lifecycle;
  bool _hasBiometrics = false;

  @override
  void initState() {
    super.initState();
    // The user may have just added a fingerprint in the phone settings.
    _lifecycle = AppLifecycleListener(onResume: _findBiometrics);
    _findBiometrics();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _findBiometrics() async {
    final hasBiometrics = await _lock.hasBiometrics();
    if (mounted) setState(() => _hasBiometrics = hasBiometrics);
  }

  Future<void> _save(String key, Object value) async {
    final result = await _lock.saveSetting(key, '$value');
    if (result case FailureResult(:final failure)) {
      MessengerService.showError(failure.message);
    }
  }

  Future<void> _setBiometrics({required bool isOn}) async {
    if (!isOn) return _save(SettingKeys.biometricUnlock, false);
    switch (await _lock.turnOnBiometrics()) {
      case Success(
        data: DeviceAuthResult.success || DeviceAuthResult.cancelled,
      ):
        break;
      case Success(data: DeviceAuthResult.lockedOut):
        MessengerService.showError(
          'Too many attempts. Unlock your phone with its screen lock first.',
        );
      case Success():
        MessengerService.showError('Fingerprint or face did not work.');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppLockCubit>().state.settings;
    final isOn = settings.isLockOn;

    return AppPage(
      title: 'App lock and privacy',
      body: PageList(
        children: [
          CardGroup(
            title: 'App lock',
            children: [
              SwitchListTile(
                title: const Text('Lock with a PIN'),
                subtitle: const Text('Asks for it when you open the app'),
                value: isOn,
                onChanged: (_) => PinRoute(turnOff: isOn).push<void>(context),
              ),
              if (isOn) ...[
                EntryTile(
                  icon: Icons.pin_outlined,
                  title: 'Change PIN',
                  onTap: () => const PinRoute().push<void>(context),
                ),
                SwitchListTile(
                  title: const Text('Fingerprint or face'),
                  subtitle: Text(
                    _hasBiometrics
                        ? 'Your PIN always works too'
                        : 'First set it up in your phone settings',
                  ),
                  value: settings.useBiometrics,
                  onChanged: _hasBiometrics || settings.useBiometrics
                      ? (isOn) => _setBiometrics(isOn: isOn)
                      : null,
                ),
              ],
            ],
          ),
          if (isOn)
            ChoiceField(
              label: 'Lock after leaving the app',
              icon: Icons.timer_outlined,
              options: [for (final delay in LockDelay.values) delay.name],
              labelOf: (name) => LockDelay.values.byName(name).label,
              initialValue: settings.lockDelay.name,
              onChanged: (name) => _save(
                SettingKeys.lockDelay,
                LockDelay.values.byName(name!).minutes,
              ),
            ),
          CardGroup(
            title: 'Privacy',
            children: [
              SwitchListTile(
                title: const Text('Hide amounts'),
                subtitle: const Text('Shows dots instead of money'),
                value: settings.hideAmounts,
                onChanged: (isOn) => _save(SettingKeys.hideAmounts, isOn),
              ),
              SwitchListTile(
                title: const Text('Hide in recent apps'),
                subtitle: const Text(
                  'Shows no preview. On Android 12 and older this also blocks '
                  'screenshots.',
                ),
                value: settings.hideInAppSwitcher,
                onChanged: (isOn) => _save(SettingKeys.hideInAppSwitcher, isOn),
              ),
              SwitchListTile(
                title: const Text('Hide notification details'),
                subtitle: const Text('Reminders do not show names or amounts'),
                value: settings.hideNotificationDetails,
                onChanged: (isOn) =>
                    _save(SettingKeys.hideNotificationDetails, isOn),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
