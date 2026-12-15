import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

@injectable
class ReminderSettingsCubit extends LoadCubit<ReminderSettings> {
  ReminderSettingsCubit(this._settings, this._notifications)
    : super(_settings.changes);

  final SettingsRepository _settings;
  final NotificationService _notifications;

  @override
  Future<Result<ReminderSettings>> fetch() async =>
      (await _settings.getSettings()).map((settings) => settings.reminders);

  /// Saves a reminder setting. Returns whether the phone will show reminders,
  /// after asking for permission if needed.
  Future<Result<bool>> setEnabled(String key, {required bool isOn}) async {
    final saved = await _settings.saveSetting(key, '$isOn');
    if (saved case FailureResult(:final failure)) {
      return Result.failure(failure);
    }
    return Result.success(!isOn || await _notifications.requestPermission());
  }
}
