import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/chart_colors.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/insights_page.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/month_picker.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/share_list.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';

class CategoryAnalysisScreen extends StatelessWidget {
  const CategoryAnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return InsightsPage(
      title: 'Category analysis',
      builder: (context, report) => [
        MonthPicker(
          report: report,
          builder: (context, month) {
            final shares = report.categoriesIn(month.month);
            return [
              if (shares.isEmpty)
                const EmptyView(
                  icon: Icons.category_outlined,
                  title: 'No spending in this month',
                  message: 'Choose another month above.',
                )
              else ...[
                SummaryCard(
                  label: 'Spent',
                  value: context.money(
                    month.expenseMinor,
                    currencyCode: report.currencyCode,
                  ),
                  stats: [
                    ('Categories', '${shares.length}'),
                    ('Largest', shares.first.name),
                  ],
                ),
                ShareList(
                  title: 'Spending by category',
                  shares: shares,
                  color: context.expenseChartColor,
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
