import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/bar_row.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';

/// Parts of a total as labelled bars, largest first.
class ShareList extends StatelessWidget {
  const ShareList({
    required this.title,
    required this.shares,
    required this.color,
    required this.currencyCode,
    super.key,
  });

  final String title;

  /// Not empty.
  final List<AmountShare> shares;
  final Color color;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final total = shares.fold(0, (sum, share) => sum + share.amountMinor);

    return CardGroup(
      title: title,
      children: [
        for (final share in shares)
          BarRow(
            icon: iconForKey(share.iconKey),
            label: share.name,
            value: context.money(share.amountMinor, currencyCode: currencyCode),
            fraction: share.amountMinor / total,
            color: color,
            caption: [
              switch ((share.amountMinor * 100 / total).round()) {
                0 => 'Less than 1%',
                final percent => '$percent%',
              },
              if (share.count == 1)
                '1 transaction'
              else
                '${share.count} transactions',
            ].join(' • '),
          ),
      ],
    );
  }
}
