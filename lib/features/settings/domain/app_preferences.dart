import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/app_date_format.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter/material.dart' show ThemeMode, TimeOfDay;

/// How the app looks, and when it reminds.
class AppPreferences extends Equatable {
  const AppPreferences({
    this.themeMode = ThemeMode.system,
    this.dateFormat = AppDateFormat.monthFirst,
    this.reminderTime = defaultReminderTime,
  });

  static const defaultReminderTime = TimeOfDay(hour: 9, minute: 0);

  final ThemeMode themeMode;
  final AppDateFormat dateFormat;
  final TimeOfDay reminderTime;

  AppPreferences copyWith({
    ThemeMode? themeMode,
    AppDateFormat? dateFormat,
    TimeOfDay? reminderTime,
  }) => AppPreferences(
    themeMode: themeMode ?? this.themeMode,
    dateFormat: dateFormat ?? this.dateFormat,
    reminderTime: reminderTime ?? this.reminderTime,
  );

  /// `HH:mm`, as it is saved.
  static String encodeTime(TimeOfDay time) =>
      '${'${time.hour}'.padLeft(2, '0')}:${'${time.minute}'.padLeft(2, '0')}';

  static TimeOfDay? decodeTime(String? text) {
    final match = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch(text ?? '');
    if (match == null) return null;
    return TimeOfDay(hour: int.parse(match[1]!), minute: int.parse(match[2]!));
  }

  @override
  List<Object?> get props => [themeMode, dateFormat, reminderTime];
}

extension AppPreferencesReader on Map<String, String> {
  /// Anything missing or unknown has its normal value.
  AppPreferences get preferences => AppPreferences(
    themeMode:
        ThemeMode.values.asNameMap()[this[SettingKeys.theme]] ??
        ThemeMode.system,
    dateFormat:
        AppDateFormat.values.asNameMap()[this[SettingKeys.dateFormat]] ??
        AppDateFormat.monthFirst,
    reminderTime:
        AppPreferences.decodeTime(this[SettingKeys.reminderTime]) ??
        AppPreferences.defaultReminderTime,
  );
}
