import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/insights_page.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/monthly_chart.dart';
import 'package:finanace_tracker/features/insights/presentation/savings_text.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';

/// Insights tab: this month at a glance, with links to each analysis.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return InsightsPage(
      title: 'Insights',
      isTab: true,
      builder: (context, report) {
        final months = report.months;
        final current = months.last;
        String money(int amount) =>
            context.money(amount, currencyCode: report.currencyCode);

        return [
          SummaryCard(
            label: 'Saved this month',
            value: money(current.savedMinor),
            stats: [
              ('Income', money(current.incomeMinor)),
              ('Expenses', money(current.expenseMinor)),
              ('Saved', current.savingsText),
            ],
          ),
          MonthlyChart(months: months, currencyCode: report.currencyCode),
        ];
      },
      footer: [
        CardGroup(
          title: 'Explore',
          children: [
            EntryTile(
              icon: Icons.compare_arrows_rounded,
              title: 'Monthly comparison',
              subtitle: 'What changed since last month',
              onTap: () => const MonthlyComparisonRoute().push<void>(context),
            ),
            EntryTile(
              icon: Icons.calendar_view_week_rounded,
              title: 'Spending patterns',
              subtitle: 'When and how often you spend',
              onTap: () => const SpendingPatternsRoute().push<void>(context),
            ),
            EntryTile(
              icon: Icons.savings_outlined,
              title: 'Savings percentage',
              subtitle: 'How much of your income you keep',
              onTap: () => const SavingsRateRoute().push<void>(context),
            ),
            EntryTile(
              icon: Icons.lightbulb_outline_rounded,
              title: 'Suggestions',
              subtitle: 'Ways to improve your finances',
              onTap: () => const FinancialInsightsRoute().push<void>(context),
            ),
            EntryTile(
              icon: Icons.category_outlined,
              title: 'Category analysis',
              onTap: () => const CategoryAnalysisRoute().push<void>(context),
            ),
            EntryTile(
              icon: Icons.trending_up_rounded,
              title: 'Income analysis',
              onTap: () => const IncomeAnalysisRoute().push<void>(context),
            ),
            EntryTile(
              icon: Icons.people_outline_rounded,
              title: 'Family members',
              subtitle: 'Who earned and spent how much',
              onTap: () => const FamilyRoute().push<void>(context),
            ),
            EntryTile(
              icon: Icons.summarize_outlined,
              title: 'Reports and export',
              onTap: () => const ReportsRoute().push<void>(context),
            ),
          ],
        ),
      ],
    );
  }
}
