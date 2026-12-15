import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/features/security/domain/pin_rules.dart';
import 'package:flutter/material.dart';

/// Keypad for a PIN. Calls [onCompleted] after the last digit and starts again
/// when that is done.
class PinPad extends StatefulWidget {
  const PinPad({
    required this.title,
    required this.onCompleted,
    super.key,
    this.message,
    this.isError = false,
    this.isEnabled = true,
    this.onBiometrics,
  });

  final String title;
  final String? message;
  final bool isError;
  final bool isEnabled;
  final Future<void> Function(String pin) onCompleted;

  /// Shows a fingerprint button when set.
  final VoidCallback? onBiometrics;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';

  Future<void> _add(int digit) async {
    if (_pin.length == PinRules.length) return;
    setState(() => _pin += '$digit');
    if (_pin.length < PinRules.length) return;
    await widget.onCompleted(_pin);
    if (mounted) setState(() => _pin = '');
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.isEnabled && _pin.length < PinRules.length;

    Widget digit(int number) => _Key(
      onPressed: isEnabled ? () => _add(number) : null,
      child: Text('$number', style: context.text.headlineSmall),
    );

    return Column(
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 48,
          color: context.colors.primary,
        ),
        Gap.v16,
        Text(
          widget.title,
          textAlign: TextAlign.center,
          style: context.text.titleLarge,
        ),
        Gap.v8,
        Semantics(
          liveRegion: true,
          child: Text(
            widget.message ?? '',
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(
              color: widget.isError
                  ? context.colors.error
                  : context.colors.onSurfaceVariant,
            ),
          ),
        ),
        Gap.v16,
        Semantics(
          label: '${_pin.length} of ${PinRules.length} digits entered',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < PinRules.length; i++)
                Padding(
                  padding: AppInsets.hXs,
                  child: Icon(
                    i < _pin.length ? Icons.circle : Icons.circle_outlined,
                    size: 16,
                    color: context.colors.primary,
                  ),
                ),
            ],
          ),
        ),
        Gap.v24,
        for (final row in const [
          [1, 2, 3],
          [4, 5, 6],
          [7, 8, 9],
        ])
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [for (final number in row) digit(number)],
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.onBiometrics case final onBiometrics?)
              _Key(
                tooltip: 'Use fingerprint or face',
                onPressed: onBiometrics,
                child: const Icon(Icons.fingerprint_rounded, size: 32),
              )
            else
              const SizedBox.square(dimension: _Key.size),
            digit(0),
            _Key(
              tooltip: 'Delete digit',
              onPressed: isEnabled && _pin.isNotEmpty
                  ? () => setState(
                      () => _pin = _pin.substring(0, _pin.length - 1),
                    )
                  : null,
              child: const Icon(Icons.backspace_outlined),
            ),
          ],
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.child, required this.onPressed, this.tooltip});

  static const double _buttonSize = 68.0;

  /// With the space around the button.
  static const double size = _buttonSize + 2 * AppSpacing.xxs;

  final Widget child;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: IconButton.filledTonal(
          tooltip: tooltip,
          onPressed: onPressed,
          constraints: const BoxConstraints.tightFor(
            width: _buttonSize,
            height: _buttonSize,
          ),
          icon: child,
        ),
      ),
    );
  }
}
