import 'dart:async';

import 'package:finanace_tracker/core/widgets/glass/glass.dart';
import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/security/device_auth_service.dart';
import 'package:finanace_tracker/core/widgets/feedback/app_dialogs.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/security/presentation/bloc/app_lock_cubit.dart';
import 'package:finanace_tracker/features/security/presentation/widgets/current_pin.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Asks for the PIN, fingerprint or face. Covers the app while it is locked.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  late final AppLockCubit _lock = context.read<AppLockCubit>();
  late final AppLifecycleListener _lifecycle;

  /// The prompt itself also pauses and resumes the app, so it opens by itself
  /// only once each time the app is shown.
  bool _hasAsked = false;
  bool _isAsking = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (!_isAsking) _hasAsked = false;
      },
      onResume: _askOnce,
    );
    final state = WidgetsBinding.instance.lifecycleState;
    // When the app locks in the background, this waits until it is back.
    if (state == null || state == AppLifecycleState.resumed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _askOnce());
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _askOnce() {
    if (!mounted || _hasAsked || !_lock.state.settings.useBiometrics) return;
    unawaited(_askBiometrics());
  }

  Future<void> _askBiometrics() async {
    if (_isAsking) return;
    _hasAsked = true;
    _isAsking = true;
    final result = await _lock.unlockWithBiometrics();
    _isAsking = false;
    if (!mounted) return;
    setState(
      () => _message = switch (result) {
        DeviceAuthResult.success || DeviceAuthResult.cancelled => null,
        DeviceAuthResult.notSetUp =>
          'No fingerprint or face is set up on this phone. Use your PIN.',
        DeviceAuthResult.lockedOut =>
          'Too many attempts with fingerprint or face. Use your PIN.',
        DeviceAuthResult.failed =>
          'Fingerprint or face did not work. Use your PIN.',
      },
    );
  }

  Future<void> _forgotPin() async {
    final isConfirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Erase all data?',
      message:
          'A forgotten PIN cannot be recovered. You can only start again: '
          'this deletes all accounts, transactions, schedules, budgets and '
          'goals from this phone. If you saved a backup file, you can restore '
          'it afterwards.',
      confirmText: 'Erase all data',
      isDestructive: true,
    );
    if (!isConfirmed) return;

    switch (await _lock.eraseEverything()) {
      case Success():
        // The open pages belong to records that no longer exist.
        final app = MessengerService.rootNavigatorKey.currentContext;
        if (app != null && app.mounted) const HomeRoute().go(app);
        MessengerService.showSuccess('All data was erased');
      case FailureResult(:final failure):
        if (mounted) setState(() => _message = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final useBiometrics = context.select(
      (AppLockCubit cubit) => cubit.state.settings.useBiometrics,
    );
    return GlassScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppInsets.allMd,
            child: Column(
              children: [
                CurrentPin(
                  title: 'Enter your PIN',
                  message: _message,
                  check: _lock.unlockWithPin,
                  onBiometrics: useBiometrics ? _askBiometrics : null,
                ),
                Gap.v8,
                TextButton(
                  onPressed: _forgotPin,
                  child: const Text('Forgot PIN?'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
