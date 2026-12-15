import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/insights_page.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/month_picker.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/monthly_chart.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';

/// A month next to the one before it, and the last six months.
class MonthlyComparisonScreen extends StatelessWidget {
  const MonthlyComparisonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return InsightsPage(
      title: 'Monthly comparison',
      builder: (context, report) => [
        MonthPicker(
          report: report,
          builder: (_, month) => [
            if (report.compare(month.month) case final comparison?)
              _Comparison(
                comparison: comparison,
                currencyCode: report.currencyCode,
              )
            else
              const EmptyView(
                icon: Icons.compare_arrows_rounded,
                title: 'Nothing to compare yet',
                message: 'There are no figures for the month before this one.',
              ),
          ],
        ),
        MonthlyChart(months: report.months, currencyCode: report.currencyCode),
        CardGroup(
          title: 'Month by month',
          subtitle: 'On the right is what you saved',
          children: [
            for (final month in report.months.reversed)
              EntryTile(
                icon: Icons.calendar_today_outlined,
                title: Formatters.formatMonth(month.month.toDateTime()),
                subtitle:
                    'Income ${context.money(month.incomeMinor, currencyCode: report.currencyCode)}\n'
                    'Expenses ${context.money(month.expenseMinor, currencyCode: report.currencyCode)}',
                value: context.money(
                  month.savedMinor,
                  currencyCode: report.currencyCode,
                ),
                valueColor: month.savedMinor < 0 ? context.colors.error : null,
              ),
          ],
        ),
      ],
    );
  }
}

class _Comparison extends StatelessWidget {
  const _Comparison({required this.comparison, required this.currencyCode});

  final MonthComparison comparison;
  final String currencyCode;

  static const _maxCategories = 6;

  @override
  Widget build(BuildContext context) {
    final MonthComparison(:current, :previous, :categories) = comparison;
    String money(int amount) =>
        context.money(amount, currencyCode: currencyCode);
    String change(int amount) => '${amount > 0 ? '+' : ''}${money(amount)}';

    /// `12% more than ₹500.00`, or only the amounts when there was nothing.
    String explain(int now, int before) {
      if (now == before) return 'Same as before';
      if (before <= 0) return 'Was ${money(before)}';
      final percent = ((now - before).abs() * 100 / before).round();
      return '${percent == 0 ? 'Slightly' : '$percent%'} '
          '${now > before ? 'more' : 'less'} than ${money(before)}';
    }

    EntryTile figure(IconData icon, String label, int now, int before) =>
        EntryTile(
          icon: icon,
          title: label,
          subtitle: explain(now, before),
          value: money(now),
        );

    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CardGroup(
          title: 'Compared with the month before',
          subtitle:
              '${context.date(current.month.toDateTime())} to '
              '${context.date(comparison.lastDay.toDateTime())}, '
              'against '
              '${context.date(previous.month.toDateTime())} to '
              '${context.date(comparison.previousLastDay.toDateTime())}',
          children: [
            figure(
              Icons.trending_up_rounded,
              'Income',
              current.incomeMinor,
              previous.incomeMinor,
            ),
            figure(
              Icons.trending_down_rounded,
              'Expenses',
              current.expenseMinor,
              previous.expenseMinor,
            ),
            figure(
              Icons.savings_outlined,
              'Saved',
              current.savedMinor,
              previous.savedMinor,
            ),
          ],
        ),
        if (categories.isNotEmpty)
          CardGroup(
            title: 'Biggest changes in spending',
            children: [
              for (final category in categories.take(_maxCategories))
                EntryTile(
                  icon: iconForKey(category.iconKey),
                  title: category.name,
                  subtitle:
                      'Was ${money(category.previousMinor)}, now '
                      '${money(category.currentMinor)}',
                  value: change(category.differenceMinor),
                ),
            ],
          ),
      ],
    );
  }
}
