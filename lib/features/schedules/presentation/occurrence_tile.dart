import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/expense_plan.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';

/// One payment of an EMI or recurring expense. Opens its transaction when
/// paid, else its confirmation page.
class OccurrenceTile extends StatelessWidget {
  const OccurrenceTile({
    required this.occurrence,
    required this.plan,
    super.key,
  });

  final ScheduledOccurrence occurrence;
  final ExpensePlan plan;

  @override
  Widget build(BuildContext context) {
    final status = occurrence.status;
    final transactionId = occurrence.transactionId;
    final date = context.date(occurrence.scheduledDate.toDateTime());
    final statusText = switch (status) {
      OccurrenceStatus.pending => null,
      OccurrenceStatus.overdue => 'Overdue',
      OccurrenceStatus.skipped => 'Skipped',
      OccurrenceStatus.cancelled => 'Cancelled',
      OccurrenceStatus.paid || OccurrenceStatus.confirmed =>
        'Paid ${context.date(occurrence.actualDate?.toDateTime())}',
    };
    final subtitle = [
      if (plan.schedule.totalInstallments case final total?)
        'Installment ${occurrence.installmentNumber} of $total',
      ?statusText,
    ].join(' • ');

    return EntryTile(
      icon: switch (status) {
        OccurrenceStatus.pending => Icons.event_outlined,
        OccurrenceStatus.overdue => Icons.error_outline_rounded,
        OccurrenceStatus.skipped ||
        OccurrenceStatus.cancelled => Icons.event_busy_outlined,
        OccurrenceStatus.paid ||
        OccurrenceStatus.confirmed => Icons.check_rounded,
      },
      title: date,
      subtitle: subtitle.isEmpty ? null : subtitle,
      value: context.money(
        occurrence.actualAmountMinor ?? occurrence.expectedAmountMinor,
        currencyCode: plan.account.currencyCode,
      ),
      valueColor: status == OccurrenceStatus.overdue
          ? context.colors.error
          : null,
      onTap: () => transactionId == null
          ? PaymentConfirmationRoute(id: occurrence.id).push<void>(context)
          : TransactionDetailsRoute(id: transactionId).push<void>(context),
    );
  }
}
