import 'dart:async';

import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/security/device_auth_service.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/security/domain/app_lock_repository.dart';
import 'package:finanace_tracker/features/security/presentation/bloc/app_lock_cubit.dart';
import 'package:finanace_tracker/features/security/presentation/widgets/pin_pad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Asks for the current PIN, and explains wrong PINs and waiting times.
class CurrentPin extends StatefulWidget {
  const CurrentPin({
    required this.title,
    required this.check,
    super.key,
    this.message,
    this.onConfirmed,
    this.onBiometrics,
  });

  final String title;
  final String? message;
  final Future<Result<PinCheck>> Function(String pin) check;

  /// Called after the correct PIN, or when a lost PIN was removed.
  final VoidCallback? onConfirmed;
  final VoidCallback? onBiometrics;

  @override
  State<CurrentPin> createState() => _CurrentPinState();
}

class _CurrentPinState extends State<CurrentPin> {
  late final AppLockCubit _lock = context.read<AppLockCubit>();
  late final Timer _clock;
  String? _error;
  bool _isPinLost = false;

  @override
  void initState() {
    super.initState();
    var wasBlocked = false;
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      final isBlocked = _lock.pinBlockedFor > Duration.zero;
      // Once more after the end, to allow input again.
      if (isBlocked || wasBlocked) setState(() => _error = null);
      wasBlocked = isBlocked;
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  Future<void> _check(String pin) async {
    final result = await widget.check(pin);
    if (!mounted) return;
    setState(() {
      _isPinLost = result.getOrNull() == PinCheck.unreadable;
      _error = switch (result) {
        Success(data: PinCheck.wrong) => _wrongPin(),
        Success() => null,
        FailureResult(:final failure) => failure.message,
      };
    });
    if (result.getOrNull() == PinCheck.correct) widget.onConfirmed?.call();
  }

  String _wrongPin() =>
      switch (AppLockCubit.attemptsLeft(_lock.state.settings.failedPins)) {
        null => 'Wrong PIN.',
        1 => 'Wrong PIN. 1 try left before you have to wait.',
        final left => 'Wrong PIN. $left tries left before you have to wait.',
      };

  Future<void> _replaceLostPin() async {
    final result = await _lock.replaceLostPin();
    switch (result) {
      case Success(data: DeviceAuthResult.success):
        MessengerService.showSuccess(
          'The app lock is off. You can set a new PIN in the settings.',
        );
        if (mounted) widget.onConfirmed?.call();
      case Success(data: DeviceAuthResult.notSetUp):
        _showError('First set up a screen lock in your phone settings.');
      case Success(data: DeviceAuthResult.cancelled):
        break;
      case Success():
        _showError('Your phone could not check its screen lock. Try again.');
      case FailureResult(:final failure):
        _showError(failure.message);
    }
  }

  void _showError(String message) {
    if (mounted) setState(() => _error = message);
  }

  static String _waitText(Duration wait) {
    final minutes = wait.inMinutes;
    final seconds = wait.inSeconds % 60;
    return minutes > 0 ? '$minutes min $seconds s' : '${seconds + 1} s';
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppLockCubit>();
    final wait = _lock.pinBlockedFor;
    final isBlocked = wait > Duration.zero;
    final error = isBlocked
        ? 'Too many wrong PINs. Try again in ${_waitText(wait)}.'
        : _error ??
              (_isPinLost
                  ? 'This phone no longer has your PIN. Use the screen lock '
                        'of your phone to turn the app lock off.'
                  : null);

    return Column(
      children: [
        PinPad(
          title: widget.title,
          message: error ?? widget.message,
          isError: error != null,
          isEnabled: !isBlocked,
          onCompleted: _check,
          onBiometrics: widget.onBiometrics,
        ),
        if (_isPinLost) ...[
          Gap.v16,
          FilledButton(
            onPressed: _replaceLostPin,
            child: const Text('Use phone screen lock'),
          ),
        ],
      ],
    );
  }
}
