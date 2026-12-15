import 'package:finanace_tracker/core/error/app_exception.dart';

/// An enum stored as text. The [code] is saved in the database, so it must
/// never change, even when the Dart name does.
abstract interface class CodedEnum {
  String get code;
}

extension CodedEnumLookup<T extends CodedEnum> on List<T> {
  /// Finds the value for a stored [code].
  T byCode(String code) => firstWhere(
    (value) => value.code == code,
    orElse: () => throw ParsingException(message: 'Unknown $T code: $code'),
  );
}
