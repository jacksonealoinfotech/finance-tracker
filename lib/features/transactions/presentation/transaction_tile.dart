import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/features/categories/presentation/category_style.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:flutter/material.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    required this.entry,
    super.key,
    this.showDate = true,
    this.accountId,
  });

  final TransactionEntry entry;

  /// Turn off in a list that is already grouped by day.
  final bool showDate;

  /// Shows a transfer as money into or out of this account.
  final String? accountId;

  /// Whether money came in. `null` for a transfer without an [accountId].
  bool? get _isIncoming => switch (entry.transaction.type) {
    TransactionType.income => true,
    TransactionType.expense => false,
    TransactionType.transfer =>
      accountId == null ? null : entry.toAccountId == accountId,
    TransactionType.debt =>
      entry.transaction.transferDirection == TransferDirection.incoming,
  };

  @override
  Widget build(BuildContext context) {
    final transaction = entry.transaction;
    final amount = context.money(
      transaction.amountMinor,
      currencyCode: entry.currencyCode,
    );

    return EntryTile(
      icon: iconForKey(
        entry.categoryIcon ??
            (transaction.type == TransactionType.debt ? 'debt' : 'transfer'),
      ),
      iconColor: switch (entry.categoryColor) {
        final hex? => categoryColor(hex),
        null => null,
      },
      title: transaction.description,
      subtitle: [
        if (entry.toAccountName case final to?)
          '${entry.accountName} → $to'
        else ...[
          if (transaction.type == TransactionType.debt)
            'Debt'
          else
            ?entry.categoryName,
          if (!showDate) entry.accountName,
        ],
        ?entry.memberName,
        if (showDate) context.date(transaction.date.toDateTime()),
      ].join(' • '),
      value: switch (_isIncoming) {
        true => '+$amount',
        false => '-$amount',
        null => amount,
      },
      valueColor: switch (_isIncoming) {
        true => context.semanticColors.success,
        false => context.colors.error,
        null => null,
      },
      onTap: () =>
          TransactionDetailsRoute(id: transaction.id).push<void>(context),
    );
  }
}
