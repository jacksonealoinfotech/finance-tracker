import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/security/domain/pin_rules.dart';
import 'package:finanace_tracker/features/security/presentation/bloc/app_lock_cubit.dart';
import 'package:finanace_tracker/features/security/presentation/widgets/current_pin.dart';
import 'package:finanace_tracker/features/security/presentation/widgets/pin_pad.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Sets or changes the PIN, or turns the app lock off. While the lock is on,
/// the current PIN comes first.
class PinScreen extends StatefulWidget {
  const PinScreen({super.key, this.turnOff = false});

  final bool turnOff;

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  late final AppLockCubit _lock = context.read<AppLockCubit>();
  late final bool _wasOn = _lock.state.settings.isLockOn;
  late bool _needsCurrentPin = _wasOn;

  /// The new PIN, until it was entered a second time.
  String? _newPin;
  String? _error;

  Future<void> _onConfirmed() async {
    if (!widget.turnOff) {
      setState(() => _needsCurrentPin = false);
      return;
    }
    _close(await _lock.turnOff(), 'The app lock is off');
  }

  Future<void> _onNewPin(String pin) async {
    final newPin = _newPin;
    if (newPin == null) {
      final isTooEasy = PinRules.isTooEasy(pin);
      setState(() {
        _newPin = isTooEasy ? null : pin;
        _error = isTooEasy ? 'This PIN is too easy to guess.' : null;
      });
    } else if (pin != newPin) {
      setState(() {
        _newPin = null;
        _error = 'The PINs were different. Start again.';
      });
    } else {
      _close(
        await _lock.setPin(pin),
        _wasOn ? 'PIN changed' : 'The app lock is on',
      );
    }
  }

  void _close(Result<void> result, String message) {
    if (!mounted) return;
    switch (result) {
      case Success():
        context.popOrFallback();
        MessengerService.showSuccess(message);
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: widget.turnOff && _wasOn
          ? 'Turn off app lock'
          : _wasOn
          ? 'Change PIN'
          : 'Set a PIN',
      body: Center(
        child: SingleChildScrollView(
          padding:
              AppInsets.allMd +
              EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
          child: _needsCurrentPin
              ? CurrentPin(
                  title: 'Enter your current PIN',
                  check: _lock.checkPin,
                  onConfirmed: _onConfirmed,
                )
              : PinPad(
                  title: _newPin == null
                      ? 'Choose a new PIN'
                      : 'Enter the new PIN again',
                  message:
                      _error ??
                      (_newPin == null
                          ? 'Remember it well: a forgotten PIN cannot be '
                                'recovered.'
                          : null),
                  isError: _error != null,
                  onCompleted: _onNewPin,
                ),
        ),
      ),
    );
  }
}
