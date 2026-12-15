import 'dart:async';

import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_date_format.dart';
import 'package:finanace_tracker/features/settings/domain/app_preferences.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter/material.dart' show ThemeMode, TimeOfDay;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

/// Holds the preferences that every screen needs, such as the theme.
@lazySingleton
class PreferencesCubit extends Cubit<AppPreferences> {
  PreferencesCubit(this._settings) : super(const AppPreferences());

  final SettingsRepository _settings;
  StreamSubscription<void>? _changes;
  int _saving = 0;

  /// Reads the saved preferences, also after a backup was restored. Call this
  /// before the first screen, so that it has the right theme.
  Future<Result<void>> start() {
    _changes ??= _settings.changes.listen((_) => unawaited(_reload()));
    return _reload();
  }

  Future<Result<void>> setThemeMode(ThemeMode mode) =>
      _save(state.copyWith(themeMode: mode), SettingKeys.theme, mode.name);

  Future<Result<void>> setDateFormat(AppDateFormat format) => _save(
    state.copyWith(dateFormat: format),
    SettingKeys.dateFormat,
    format.name,
  );

  Future<Result<void>> setReminderTime(TimeOfDay time) => _save(
    state.copyWith(reminderTime: time),
    SettingKeys.reminderTime,
    AppPreferences.encodeTime(time),
  );

  /// Shows the new value at once, and the saved one again if saving fails.
  Future<Result<void>> _save(
    AppPreferences preferences,
    String key,
    String value,
  ) async {
    emit(preferences);
    _saving++;
    final result = await _settings.saveSetting(key, value);
    _saving--;
    await _reload();
    return result;
  }

  /// Keeps the current preferences when the saved ones cannot be read.
  Future<Result<void>> _reload() async {
    final result = await _settings.getSettings();
    // While saving, the stored value may still be the old one.
    if (isClosed || _saving > 0) return result;
    if (result case Success(:final data)) emit(data.preferences);
    return result;
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }
}
