import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';

/// A debt in a list, with what is left to pay. Opens its details.
class DebtTile extends StatelessWidget {
  const DebtTile({required this.debt, super.key});

  final Debt debt;

  @override
  Widget build(BuildContext context) {
    final isOverdue = debt.isOverdue(CalendarDate.today());

    return EntryTile(
      icon: Icons.handshake_outlined,
      title: debt.lenderName,
      subtitle: [
        debt.dueText(context) ?? 'Borrowed',
        ?debt.memberName,
      ].join(' • '),
      value: context.money(
        debt.remainingMinor,
        currencyCode: debt.currencyCode,
      ),
      valueColor: isOverdue ? context.colors.error : null,
      onTap: () => DebtDetailsRoute(id: debt.id).push<void>(context),
    );
  }
}

extension DebtLabels on Debt {
  /// `null` for an unpaid debt without a due date.
  String? dueText(BuildContext context) {
    if (isPaid) return 'Paid back';
    final date = dueDate;
    if (date == null) return null;
    final today = CalendarDate.today();
    if (date == today) return 'Due today';
    final day = context.date(date.toDateTime());
    return date < today ? 'Overdue since $day' : 'Due $day';
  }
}
