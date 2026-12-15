import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:finanace_tracker/features/transactions/domain/services/transfer_preview.dart';
import 'package:flutter/material.dart';

/// Shows the new balances before a transfer is saved, with a warning when an
/// account would go below zero. That is allowed, because records can be added
/// in any order.
class TransferBalances extends StatelessWidget {
  const TransferBalances({required this.changes, super.key});

  final List<BalanceChange> changes;

  @override
  Widget build(BuildContext context) {
    return CardGroup(
      title: 'After this transfer',
      children: [
        for (final change in changes) _ChangeRow(change: change),
        for (final change in changes)
          if (change.isOverdrawn)
            Padding(
              padding: AppInsets.allMd,
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: context.colors.error,
                  ),
                  Gap.h12,
                  Expanded(
                    child: Text(
                      '${change.account.name} would go below zero. '
                      'You can still save.',
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this.change});

  final BalanceChange change;

  @override
  Widget build(BuildContext context) {
    final account = change.account;
    String money(int amount) =>
        context.money(amount, currencyCode: account.currencyCode);

    return EntryTile(
      icon: account.type.icon,
      title: account.name,
      subtitle: 'Now ${money(change.beforeMinor)}',
      value: money(change.afterMinor),
      valueColor: change.isOverdrawn ? context.colors.error : null,
    );
  }
}
