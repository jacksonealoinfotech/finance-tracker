import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/chart_colors.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/insights_page.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/bar_row.dart';
import 'package:finanace_tracker/features/insights/presentation/savings_text.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';

import 'package:finanace_tracker/features/insights/domain/services/financial_advisor.dart';

/// How much of the income is left, per month.
class SavingsRateScreen extends StatelessWidget {
  const SavingsRateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return InsightsPage(
      title: 'Savings percentage',
      builder: (context, report) {
        final months = report.months;
        final current = months.last;
        final withIncome = [
          for (final month in months)
            if (month.incomeMinor > 0) month,
        ];
        final total = MonthlySummary(
          month: current.month,
          incomeMinor: months.fold(0, (sum, month) => sum + month.incomeMinor),
          expenseMinor: months.fold(
            0,
            (sum, month) => sum + month.expenseMinor,
          ),
        );
        String money(int amount) =>
            context.money(amount, currencyCode: report.currencyCode);

        return [
          SummaryCard(
            label: 'Saved this month',
            value: current.savingsPercent == null
                ? 'No income yet'
                : current.savingsText,
            stats: [
              ('Last 6 months', total.savingsText),
              ('In total', money(total.savedMinor)),
            ],
          ),
          if (withIncome.isNotEmpty)
            CardGroup(
              title: 'By month',
              subtitle:
                  'Income that you did not spend. A common goal is '
                  '${FinancialAdvisor.savingsGoal}%.',
              children: [
                for (final month in months.reversed)
                  if (!month.isEmpty)
                    BarRow(
                      label: Formatters.formatMonth(month.month.toDateTime()),
                      value: month.savingsText,
                      fraction: (month.savingsPercent ?? 0) / 100,
                      color: context.incomeChartColor,
                      caption: month.incomeMinor == 0
                          ? 'No income, ${money(month.expenseMinor)} spent'
                          : month.savedMinor < 0
                          ? 'Spent ${money(-month.savedMinor)} more than you '
                                'earned'
                          : '${money(month.savedMinor)} of '
                                '${money(month.incomeMinor)}',
                    ),
              ],
            ),
          Text(
            'This month changes until it is over. Transfers between your '
            'accounts do not count.',
            style: context.text.bodySmall,
          ),
        ];
      },
    );
  }
}
