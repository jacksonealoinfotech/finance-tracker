/// Rules for choosing and guessing a PIN.
abstract final class PinRules {
  static const length = 4;

  /// Wrong PINs before the first wait.
  static const freeAttempts = 5;

  static const _waits = [
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
    Duration(hours: 1),
  ];

  static Duration get longestWait => _waits.last;

  /// How long to wait after this many wrong PINs; `null` for no wait.
  static Duration? waitAfter(int failedPins) {
    final index = failedPins - freeAttempts;
    if (index < 0) return null;
    return index < _waits.length ? _waits[index] : longestWait;
  }

  /// Whether [pin] is one of the first that anybody would try: the same digit
  /// four times, or digits in order such as 1234 or 4321.
  static bool isTooEasy(String pin) {
    final digits = pin.codeUnits;
    final steps = {
      for (var i = 1; i < digits.length; i++) digits[i] - digits[i - 1],
    };
    return steps.length == 1 && steps.single.abs() <= 1;
  }
}
