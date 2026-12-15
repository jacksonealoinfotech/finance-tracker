import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/features/debts/domain/repositories/debt_repository.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/security/redacting_logger.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/change_sync.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/security/domain/security_settings.dart';
import 'package:finanace_tracker/features/settings/domain/app_preferences.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:injectable/injectable.dart';

/// One notification about a scheduled payment or borrowed money.
class PaymentReminder extends Equatable {
  const PaymentReminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.location,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;

  /// The page to open.
  final String location;

  @override
  List<Object?> get props => [id, at, title, body, location];
}

/// Keeps the phone's scheduled notifications equal to the open payments.
///
/// It runs after every saved change, so paying, skipping, editing or stopping
/// a payment also updates its reminder.
@lazySingleton
class PaymentReminderService {
  PaymentReminderService(
    this._schedules,
    this._settings,
    this._notifications,
    this._logger,
    this._debts, {
    @ignoreParam this.now = DateTime.now,
  });

  /// iOS keeps at most 64 scheduled notifications. The rest follow the next
  /// time the app is used.
  static const _maxReminders = 50;
  static const _daysAhead = 365;

  final RecurringScheduleRepository _schedules;
  final SettingsRepository _settings;
  final NotificationService _notifications;
  final RedactingLogger _logger;
  final DebtRepository _debts;
  final DateTime Function() now;

  late final _changes = ChangeSync(
    _sync,
    onError: (error, stackTrace) =>
        _logger.error('Could not update reminders', error, stackTrace),
  );

  /// Updates the reminders now and after every change.
  void start() => _changes.start(_schedules.changes);

  Future<void> sync() => _changes.run();

  @disposeMethod
  Future<void> dispose() => _changes.dispose();

  Future<void> _sync() async {
    final now = this.now();
    final settings = await _settings.getSettings();
    final payments = await _schedules.getDuePayments(
      // Yesterday's payments may still get their overdue reminder.
      from: CalendarDate.fromDateTime(now).addDays(-1),
      through: CalendarDate.fromDateTime(now).addDays(_daysAhead),
      page: const PageRequest(limit: 1000),
    );

    final debts = await _debts.getDebts(unpaidOnly: true);

    switch ((settings, payments, debts)) {
      case (FailureResult(:final failure), _, _) ||
          (_, FailureResult(:final failure), _) ||
          (_, _, FailureResult(:final failure)):
        _logger.error('Could not read reminders', failure);
      case (
        Success(data: final settings),
        Success(data: final payments),
        Success(data: final debts),
      ):
        final reminders = plan(
          payments,
          settings.reminders,
          now,
          debts: debts,
          time: settings.preferences.reminderTime,
          hideDetails: settings.security.hideNotificationDetails,
        );
        final wanted = {for (final reminder in reminders) reminder.id};
        for (final id in await _notifications.getScheduledIds()) {
          if (!wanted.contains(id)) await _notifications.cancelNotification(id);
        }
        for (final reminder in reminders) {
          await _notifications.scheduleNotification(
            id: reminder.id,
            title: reminder.title,
            body: reminder.body,
            at: reminder.at,
            payload: reminder.location,
          );
        }
    }
  }

  /// The next reminders, soonest first. With [hideDetails] they do not say
  /// what or how much, because others can read them on a locked phone.
  static List<PaymentReminder> plan(
    List<DuePayment> payments,
    ReminderSettings settings,
    DateTime now, {
    List<Debt> debts = const [],
    TimeOfDay time = AppPreferences.defaultReminderTime,
    bool hideDetails = false,
  }) {
    final reminders = [
      for (final payment in payments)
        if (payment.type == ScheduleType.income
            ? settings.income
            : settings.payments) ...[
          ?_reminderFor(payment, now, time),
          ?_overdueReminderFor(payment, now, time),
        ],
      if (settings.payments)
        for (final debt in debts) ?_debtReminderFor(debt, now, time),
    ]..sort((a, b) => a.at.compareTo(b.at));
    return [
      for (final reminder in reminders.take(_maxReminders))
        if (hideDetails) _withoutDetails(reminder) else reminder,
    ];
  }

  static PaymentReminder _withoutDetails(PaymentReminder reminder) =>
      PaymentReminder(
        id: reminder.id,
        at: reminder.at,
        title: 'Payment reminder',
        body: 'Open the app to see the details.',
        location: reminder.location,
      );

  static DateTime _at(CalendarDate day, TimeOfDay time) =>
      DateTime(day.year, day.month, day.day, time.hour, time.minute);

  /// On the day before the due date. After that it moves to the due date.
  static PaymentReminder? _debtReminderFor(
    Debt debt,
    DateTime now,
    TimeOfDay time,
  ) {
    final due = debt.dueDate;
    if (due == null) return null;
    for (final (days, day) in const [(1, 'tomorrow'), (0, 'today')]) {
      final at = _at(due.addDays(-days), time);
      if (!at.isAfter(now)) continue;

      final amount = Formatters.formatCurrency(
        debt.remainingMinor,
        currency: AppCurrency.fromCode(debt.currencyCode),
      );
      return PaymentReminder(
        id: int.parse(debt.id.substring(0, 7), radix: 16),
        at: at,
        title: 'Pay back ${debt.lenderName} $day',
        body: '$amount is pending. Tap to record a payment.',
        location: '/debts/${debt.id}',
      );
    }
    return null;
  }

  static PaymentReminder? _reminderFor(
    DuePayment payment,
    DateTime now,
    TimeOfDay time,
  ) {
    final reminderDays = payment.reminderDaysBefore;
    if (reminderDays == null) return null;

    final isIncome = payment.type == ScheduleType.income;
    final occurrence = payment.occurrence;
    final due = occurrence.scheduledDate;
    // Income can only be confirmed once it is there. When it is too late for
    // the chosen day, the due day is used.
    for (final days in {if (!isIncome) reminderDays, 0}) {
      final day = due.addDays(-days);
      final at = _at(day, time);
      if (!at.isAfter(now)) continue;

      final amount = Formatters.formatCurrency(
        occurrence.expectedAmountMinor,
        currency: AppCurrency.fromCode(payment.currencyCode),
      );
      final when = switch (days) {
        0 => 'today',
        1 => 'tomorrow',
        _ => 'in $days days',
      };
      return PaymentReminder(
        // Notification ids are 32-bit numbers; this is the start of the UUID.
        id: int.parse(occurrence.id.substring(0, 7), radix: 16),
        at: at,
        title: isIncome
            ? '${payment.name} is expected $when'
            : '${payment.name} is due $when',
        body: isIncome
            ? '$amount to ${payment.accountName}. Tap to confirm when it '
                  'arrives.'
            : '$amount from ${payment.accountName}. Tap to confirm when it is '
                  'paid.',
        location: '/payments/${occurrence.id}/confirm',
      );
    }
    return null;
  }

  /// One more reminder on the day after the due day. Paying or skipping the
  /// payment before that removes it. Income has none: it may arrive late.
  static PaymentReminder? _overdueReminderFor(
    DuePayment payment,
    DateTime now,
    TimeOfDay time,
  ) {
    if (payment.type == ScheduleType.income ||
        payment.reminderDaysBefore == null) {
      return null;
    }
    final occurrence = payment.occurrence;
    final day = occurrence.scheduledDate.addDays(1);
    final at = _at(day, time);
    if (!at.isAfter(now)) return null;

    final amount = Formatters.formatCurrency(
      occurrence.expectedAmountMinor,
      currency: AppCurrency.fromCode(payment.currencyCode),
    );
    return PaymentReminder(
      // The end of the UUID, so that it differs from the first reminder.
      id: int.parse(
        occurrence.id.substring(occurrence.id.length - 7),
        radix: 16,
      ),
      at: at,
      title: '${payment.name} is overdue',
      body:
          '$amount from ${payment.accountName} was due yesterday. Tap to '
          'confirm or skip it.',
      location: '/payments/${occurrence.id}/confirm',
    );
  }
}
