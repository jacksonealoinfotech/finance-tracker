import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/chart_colors.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/insights_page.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/bar_row.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';

/// When, how often and on what the user spends.
class SpendingPatternsScreen extends StatelessWidget {
  const SpendingPatternsScreen({super.key});

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  Widget build(BuildContext context) {
    return InsightsPage(
      title: 'Spending patterns',
      builder: (context, report) {
        final pattern = report.spendingPattern;
        if (pattern == null) {
          return const [
            EmptyView(
              icon: Icons.calendar_view_week_rounded,
              title: 'No recent spending',
              message: 'Expenses of the last 90 days appear here.',
            ),
          ];
        }
        String money(int amount) =>
            context.money(amount, currencyCode: report.currencyCode);
        final color = context.expenseChartColor;
        final averages = pattern.weekdayAverages;
        final highestAverage = averages.reduce((a, b) => a > b ? a : b);

        return [
          SummaryCard(
            label: 'Everyday spending, per day',
            value: money(pattern.dailyAverageMinor),
            statsTitle: '${context.date(pattern.from.toDateTime())} to today',
            stats: [
              ('Purchases', '${pattern.everydayCount}'),
              ('Typical purchase', money(pattern.averagePurchaseMinor)),
            ],
          ),
          CardGroup(
            title: 'Fixed and everyday',
            children: [
              for (final (icon, label, amount) in [
                (
                  Icons.event_repeat_rounded,
                  'EMIs and recurring expenses',
                  pattern.scheduledMinor,
                ),
                (
                  Icons.shopping_bag_outlined,
                  'Everyday spending',
                  pattern.everydayMinor,
                ),
              ])
                BarRow(
                  icon: icon,
                  label: label,
                  value: money(amount),
                  fraction: amount / pattern.totalMinor,
                  color: color,
                  caption:
                      '${(amount * 100 / pattern.totalMinor).round()}% of '
                      'spending',
                ),
            ],
          ),
          if (highestAverage > 0)
            CardGroup(
              title: 'Average by weekday',
              subtitle:
                  'You spend most on '
                  '${_weekdays[averages.indexOf(highestAverage)]}s. Without '
                  'EMIs and recurring expenses.',
              children: [
                for (final (index, average) in averages.indexed)
                  BarRow(
                    label: _weekdays[index],
                    value: money(average),
                    fraction: average / highestAverage,
                    color: color,
                  ),
              ],
            ),
          if (pattern.mostFrequent.isNotEmpty)
            CardGroup(
              title: 'Most frequent',
              children: [
                for (final category in pattern.mostFrequent)
                  EntryTile(
                    icon: iconForKey(category.iconKey),
                    title: category.name,
                    subtitle: category.count == 1
                        ? '1 purchase'
                        : '${category.count} purchases',
                    value: money(category.amountMinor),
                  ),
                if (pattern.highestDay case final day?)
                  EntryTile(
                    icon: Icons.local_fire_department_outlined,
                    title: 'Highest day',
                    subtitle: context.date(day.date.toDateTime()),
                    value: money(day.amountMinor),
                  ),
              ],
            ),
        ];
      },
    );
  }
}
