/// Converts typed amounts to paise/cents without floating-point numbers.
abstract final class MoneyParser {
  static final RegExp _pattern = RegExp(
    r'^(?=.*\d)(\d{0,13})(?:\.(\d{0,2}))?$',
  );

  /// Reads an amount such as `1,250.50` as `125050`. Returns `null` when
  /// [text] is not an amount with at most two decimals.
  static int? tryParse(String text) {
    final match = _pattern.firstMatch(text.trim().replaceAll(',', ''));
    if (match == null) return null;
    final fraction = (match[2] ?? '').padRight(2, '0');
    return int.parse('0${match[1]}') * 100 + int.parse(fraction);
  }

  /// The opposite of [tryParse], for filling in a form: `125050` gives
  /// `1250.50`. [minorUnits] must not be negative.
  static String format(int minorUnits) {
    final fraction = '${minorUnits % 100}'.padLeft(2, '0');
    return '${minorUnits ~/ 100}.$fraction';
  }
}
