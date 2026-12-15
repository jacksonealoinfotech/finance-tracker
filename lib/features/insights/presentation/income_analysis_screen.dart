import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/chart_colors.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/insights_page.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/month_picker.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/share_list.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';

class IncomeAnalysisScreen extends StatelessWidget {
  const IncomeAnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return InsightsPage(
      title: 'Income analysis',
      builder: (context, report) => [
        MonthPicker(
          report: report,
          builder: (context, month) {
            final shares = report.incomeIn(month.month);
            return [
              if (shares.isEmpty)
                const EmptyView(
                  icon: Icons.trending_up_rounded,
                  title: 'No income in this month',
                  message: 'Choose another month above.',
                )
              else ...[
                SummaryCard(
                  label: 'Received',
                  value: context.money(
                    month.incomeMinor,
                    currencyCode: report.currencyCode,
                  ),
                  stats: [
                    ('Sources', '${shares.length}'),
                    ('Largest', shares.first.name),
                  ],
                ),
                ShareList(
                  title: 'By source',
                  shares: shares,
                  color: context.incomeChartColor,
                  currencyCode: report.currencyCode,
                ),
              ],
            ];
          },
        ),
      ],
    );
  }
}
