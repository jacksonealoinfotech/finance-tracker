import 'dart:math' as math;

import 'package:finanace_tracker/core/widgets/glass/glass.dart';
import 'package:finanace_tracker/core/widgets/animations/animated_values.dart';
import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_radius.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/chart_colors.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Income and expense columns for each month. Tap a month for its amounts;
/// the monthly comparison screen lists the same numbers.
class MonthlyChart extends StatelessWidget {
  const MonthlyChart({
    required this.months,
    required this.currencyCode,
    super.key,
  });

  final List<MonthlySummary> months;
  final String currencyCode;

  static const double _height = 140;

  @override
  Widget build(BuildContext context) {
    final highest = months
        .expand((month) => [month.incomeMinor, month.expenseMinor])
        .fold(1, math.max);

    String money(int amount) =>
        context.money(amount, currencyCode: currencyCode);

    Widget bar(int amount, Color color) => AnimatedValue(
      value: amount / highest,
      builder: (_, share) => Container(
        width: 12,
        height: _height * share,
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xs),
          ),
        ),
      ),
    );

    Widget legend(String label, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: color),
        Gap.h8,
        Text(label, style: context.text.labelMedium),
      ],
    );

    return GlassCard(
      child: Padding(
        padding: AppInsets.allMd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Last 6 months', style: context.text.titleMedium),
            Text('Tap a month for amounts', style: context.text.bodySmall),
            Gap.v12,
            Wrap(
              spacing: AppSpacing.md,
              children: [
                legend('Income', context.incomeChartColor),
                legend('Expenses', context.expenseChartColor),
              ],
            ),
            Gap.v16,
            Row(
              children: [
                for (final month in months)
                  Expanded(
                    child: Tooltip(
                      triggerMode: TooltipTriggerMode.tap,
                      message:
                          '${DateFormat('MMMM').format(month.month.toDateTime())}\n'
                          'Income ${money(month.incomeMinor)}\n'
                          'Expenses ${money(month.expenseMinor)}',
                      child: ColoredBox(
                        // Makes the empty space around the bars tappable.
                        color: Colors.transparent,
                        child: Column(
                          children: [
                            SizedBox(
                              height: _height,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  bar(
                                    month.incomeMinor,
                                    context.incomeChartColor,
                                  ),
                                  Gap.h2,
                                  bar(
                                    month.expenseMinor,
                                    context.expenseChartColor,
                                  ),
                                ],
                              ),
                            ),
                            const Divider(),
                            Gap.v4,
                            Text(
                              DateFormat('MMM')
                                  .format(month.month.toDateTime()),
                              style: context.text.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
