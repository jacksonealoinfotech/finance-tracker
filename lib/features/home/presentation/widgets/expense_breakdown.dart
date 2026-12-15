import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_radius.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/features/categories/presentation/category_style.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:flutter/material.dart';

/// Where the money went: the largest categories, and the rest together.
class ExpenseBreakdown extends StatelessWidget {
  const ExpenseBreakdown({
    required this.title,
    required this.subtitle,
    required this.totals,
    required this.currencyCode,
    super.key,
  });

  final String title;
  final String subtitle;

  /// Largest first, not empty.
  final List<CategoryTotal> totals;
  final String currencyCode;

  static const _maxRows = 5;

  static int _sum(Iterable<CategoryTotal> totals) =>
      totals.fold(0, (sum, item) => sum + item.amountMinor);

  @override
  Widget build(BuildContext context) {
    final total = _sum(totals);
    // Grouping a single category would only hide its name.
    final shown = totals.length <= _maxRows
        ? totals
        : totals.take(_maxRows - 1).toList();
    final rest = totals.skip(shown.length).toList();

    Widget row(String icon, Color? color, String name, int amount) => _Row(
      icon: iconForKey(icon),
      color: color,
      name: name,
      amount: context.money(amount, currencyCode: currencyCode),
      share: amount / total,
    );

    return CardGroup(
      title: title,
      subtitle: subtitle,
      children: [
        Padding(
          padding: AppInsets.allMd,
          child: Column(
            spacing: AppSpacing.md,
            children: [
              for (final item in shown)
                row(
                  item.icon,
                  categoryColor(item.color),
                  item.name,
                  item.amountMinor,
                ),
              if (rest.isNotEmpty)
                row(
                  'other',
                  null,
                  '${rest.length} more categories',
                  _sum(rest),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.color,
    required this.name,
    required this.amount,
    required this.share,
  });

  final IconData icon;
  final Color? color;
  final String name;
  final String amount;

  /// From 0 to 1.
  final double share;

  @override
  Widget build(BuildContext context) {
    final percent = (share * 100).round();

    return MergeSemantics(
      child: Column(
        children: [
          Row(
            children: [
              IconAvatar(icon: icon, color: color, radius: 16),
              Gap.h12,
              Expanded(child: Text(name, style: context.text.bodyMedium)),
              Gap.h8,
              Text(amount, style: context.text.titleSmall),
              Gap.h8,
              Text(
                percent == 0 ? '<1%' : '$percent%',
                style: context.text.bodySmall,
              ),
            ],
          ),
          Gap.v8,
          // The text above already says the same.
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: share,
              minHeight: 6,
              borderRadius: AppRadius.borderFull,
            ),
          ),
        ],
      ),
    );
  }
}
