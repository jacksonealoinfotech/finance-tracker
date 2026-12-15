import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/security/redacting_logger.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/change_sync.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/budgets/domain/repositories/budget_repository.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/security/domain/security_settings.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:injectable/injectable.dart';

/// Tells the user once a month when a budget is close to its limit, and once
/// more when it is over.
///
/// It checks after every saved change. The database remembers what was said.
/// When the spending drops or the limit is raised, that is forgotten, so that
/// reaching the limit again gives a new alert.
@lazySingleton
class BudgetAlertService {
  BudgetAlertService(
    this._budgets,
    this._settings,
    this._profiles,
    this._notifications,
    this._logger, {
    @ignoreParam this.now = DateTime.now,
  });

  static const _location = '/budgets';

  final BudgetRepository _budgets;
  final SettingsRepository _settings;
  final ProfileRepository _profiles;
  final NotificationService _notifications;
  final RedactingLogger _logger;
  final DateTime Function() now;

  late final _sync = ChangeSync(
    _check,
    onError: (error, stackTrace) =>
        _logger.error('Could not check budgets', error, stackTrace),
  );

  /// Checks the budgets now and after every change.
  void start() => _sync.start(_budgets.changes);

  Future<void> sync() => _sync.run();

  @disposeMethod
  Future<void> dispose() => _sync.dispose();

  Future<void> _check() async {
    final settings = await _settings.getSettings();
    if (settings case Success(:final data) when !data.reminders.budgets) return;

    final month = CalendarDate.fromDateTime(now());
    final currency = _profiles.getProfile()?.currency ?? AppCurrency.inr;
    final progress = await _budgets.getMonthlyProgress(
      month: month,
      currencyCode: currency.code,
    );
    final known = await _budgets.getAlerts(month);

    switch ((settings, progress, known)) {
      case (FailureResult(:final failure), _, _) ||
          (_, FailureResult(:final failure), _) ||
          (_, _, FailureResult(:final failure)):
        _logger.error('Could not read budgets', failure);
      case (
        Success(data: final settings),
        Success(data: final items),
        Success(data: final known),
      ):
        final current = {for (final item in items) ...item.alerts};
        final added = current.difference(known);
        final removed = known.difference(current);
        // Saving reports a change, which leads back here.
        if (added.isEmpty && removed.isEmpty) return;

        final saved = await _budgets.saveAlerts(
          month,
          added: added,
          removed: removed,
        );
        if (saved case FailureResult(:final failure)) {
          _logger.error('Could not save budget alerts', failure);
          return;
        }
        for (final alert in removed) {
          await _notifications.cancelNotification(_idOf(alert.budgetId));
        }
        for (final item in items) {
          // Going straight over the limit gives one alert, not two.
          if (item.alerts.lastOrNull case final alert?
              when added.contains(alert)) {
            await _show(
              item,
              currency,
              hideDetails: settings.security.hideNotificationDetails,
            );
          }
        }
    }
  }

  /// Both alerts of a budget share an id, so that the second one replaces the
  /// first. Notification ids are 32-bit numbers; this is the start of the UUID.
  static int _idOf(String budgetId) =>
      int.parse(budgetId.substring(0, 7), radix: 16);

  Future<void> _show(
    BudgetProgress item,
    AppCurrency currency, {
    required bool hideDetails,
  }) {
    if (hideDetails) {
      return _notifications.showNotification(
        id: _idOf(item.budget.id),
        title: 'Budget alert',
        body: 'Open the app to see the details.',
        payload: _location,
        channel: NotificationChannel.budgets,
      );
    }

    String money(int amount) =>
        Formatters.formatCurrency(amount, currency: currency);

    final name = switch (item.categoryName) {
      final category? => '$category budget',
      null => 'Monthly budget',
    };
    final limit = money(item.budget.amountMinor);

    return _notifications.showNotification(
      id: _idOf(item.budget.id),
      title: item.isOverLimit
          ? '$name is over the limit'
          : item.leftMinor == 0
          ? '$name is used up'
          : '$name is ${(item.progress * 100).floor()}% used',
      body: item.isOverLimit
          ? 'You spent ${money(item.spentMinor)} of $limit this month.'
          : '${money(item.leftMinor)} of $limit is left this month.',
      payload: _location,
      channel: NotificationChannel.budgets,
    );
  }
}
