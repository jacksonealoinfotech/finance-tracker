import 'package:finanace_tracker/core/result/result.dart';

/// Keys of the `app_settings` table.
abstract final class SettingKeys {
  static const theme = 'theme';
  static const dateFormat = 'date_format';
  static const reminderTime = 'reminder_time';
  static const paymentReminders = 'payment_reminders';
  static const budgetAlerts = 'budget_alerts';
  static const salaryReminders = 'salary_reminders';
  static const lastBackupAt = 'last_backup_at';
  static const appLock = 'app_lock';
  static const biometricUnlock = 'biometric_unlock';
  static const lockDelay = 'lock_delay';
  static const hideInAppSwitcher = 'hide_in_app_switcher';
  static const hideAmounts = 'hide_amounts';
  static const hideNotificationDetails = 'hide_notification_details';
  static const failedPins = 'failed_pins';
  static const pinBlockedUntil = 'pin_blocked_until';

  /// These belong to this phone. Backups leave them out, so that restoring one
  /// can never turn off the app lock.
  static const Set<String> onThisPhone = {
    appLock,
    biometricUnlock,
    lockDelay,
    hideInAppSwitcher,
    hideAmounts,
    hideNotificationDetails,
    failedPins,
    pinBlockedUntil,
  };
}

/// Which kinds of reminders the user wants on the phone.
typedef ReminderSettings = ({bool payments, bool income, bool budgets});

extension ReminderSettingsReader on Map<String, String> {
  /// All of them are on until the user turns them off.
  ReminderSettings get reminders => (
    payments: this[SettingKeys.paymentReminders] != 'false',
    income: this[SettingKeys.salaryReminders] != 'false',
    budgets: this[SettingKeys.budgetAlerts] != 'false',
  );
}

/// App settings as text, by key.
abstract interface class SettingsRepository {
  /// Emits after every saved change.
  Stream<void> get changes;

  Future<Result<Map<String, String>>> getSettings();

  /// `null` when the setting was never saved.
  Future<Result<String?>> getSetting(String key);

  Future<Result<void>> saveSetting(String key, String value);

  Future<Result<void>> removeSetting(String key);
}
