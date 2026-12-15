import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/presentation/schedule_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';

/// A scheduled payment that is not confirmed yet. Opens its confirmation page.
class DuePaymentTile extends StatelessWidget {
  const DuePaymentTile({
    required this.payment,
    required this.today,
    super.key,
    this.showReminder = false,
  });

  final DuePayment payment;
  final CalendarDate today;

  /// Adds when the user is reminded, unless the payment is overdue.
  final bool showReminder;

  @override
  Widget build(BuildContext context) {
    final due = payment.occurrence.scheduledDate;
    final day = due == today
        ? 'today'
        : due == today.addDays(1)
        ? 'tomorrow'
        : context.date(due.toDateTime());
    final isLate = payment.occurrence.status == OccurrenceStatus.overdue;
    final isIncome = payment.type == ScheduleType.income;

    final status = isLate
        ? 'Overdue since $day'
        : isIncome
        ? 'Expected from $day'
        : 'Due $day';

    return EntryTile(
      icon: iconForKey(
        payment.iconKey ?? scheduleIconKey(payment.type, payment.category),
      ),
      title: payment.name,
      subtitle: showReminder && !isLate
          ? '$status\nReminder: ${reminderLabel(payment.reminderDaysBefore)}'
          : status,
      value: context.money(
        payment.occurrence.expectedAmountMinor,
        currencyCode: payment.currencyCode,
      ),
      valueColor: isLate ? context.colors.error : null,
      onTap: () =>
          PaymentConfirmationRoute(id: payment.occurrence.id)
              .push<void>(context),
    );
  }
}
