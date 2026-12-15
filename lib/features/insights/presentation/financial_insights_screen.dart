import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';

import 'package:finanace_tracker/features/insights/domain/services/financial_advisor.dart';
import 'package:finanace_tracker/features/insights/presentation/bloc/suggestions_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Suggestions for improving the user's finances, most urgent first.
class FinancialInsightsScreen extends StatelessWidget {
  const FinancialInsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Suggestions',
      body: BlocProvider<SuggestionsCubit>(
        create: (_) => getIt<SuggestionsCubit>(),
        child: LoadView<SuggestionsCubit, Suggestions>(
          builder: (context, data) {
            final improve = data.items.where((item) => !item.isPositive);
            final good = data.items.where((item) => item.isPositive);

            return PageList(
              children: [
                if (data.items.isEmpty)
                  const EmptyView(
                    icon: Icons.lightbulb_outline_rounded,
                    title: 'No suggestions yet',
                    message:
                        'They need at least one full month of income and '
                        'expenses.',
                  ),
                for (final (title, items) in [
                  ('What you can improve', improve),
                  ('Going well', good),
                ])
                  if (items.isNotEmpty)
                    CardGroup(
                      title: title,
                      children: [
                        for (final item in items)
                          _SuggestionTile(
                            suggestion: item,
                            currencyCode: data.report.currencyCode,
                          ),
                      ],
                    ),
                if (data.items.isNotEmpty)
                  Text(
                    'Based on what you recorded and common rules of thumb. '
                    'This is not professional financial advice.',
                    style: context.text.bodySmall,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({required this.suggestion, required this.currencyCode});

  final Suggestion suggestion;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    String money(int amount) =>
        context.money(amount, currencyCode: currencyCode);
    String months(double months) =>
        '${months.toStringAsFixed(1)} months of spending';

    final (icon, title, message, VoidCallback onTap) = switch (suggestion) {
      OverduePayments(:final count) => (
        Icons.error_outline_rounded,
        count == 1 ? '1 payment is overdue' : '$count payments are overdue',
        'Pay it soon to avoid late fees, or confirm it if you already paid.',
        () => const UpcomingPaymentsRoute().push<void>(context),
      ),
      SpentMoreThanEarned(:final month, :final amountMinor) => (
        Icons.warning_amber_rounded,
        'You spent more than you earned',
        'In ${Formatters.formatMonth(month.toDateTime())} your expenses were '
            '${money(amountMinor)} higher than your income.',
        () => const CategoryAnalysisRoute().push<void>(context),
      ),
      LowSavings(:final percent, :final monthlyCutMinor) => (
        Icons.savings_outlined,
        'Save more each month',
        '${percent > 0 ? 'You keep ${percent.round()}% of your income. ' : ''}'
            'Spending ${money(monthlyCutMinor)} less each month would bring '
            'your savings to ${FinancialAdvisor.savingsGoal}%.',
        () => const SavingsRateRoute().push<void>(context),
      ),
      GoodSavings(:final percent) => (
        Icons.savings_outlined,
        'You save ${percent.round()}% of your income',
        'That is at or above the common goal of '
            '${FinancialAdvisor.savingsGoal}%.',
        () => const SavingsRateRoute().push<void>(context),
      ),
      HighLoanPayments(:final percent, :final monthlyMinor) => (
        Icons.account_balance_outlined,
        'EMIs take ${percent.round()}% of your income',
        'That is ${money(monthlyMinor)} each month. Try to stay below '
            '${FinancialAdvisor.loanLimit}% and avoid new loans for now.',
        () => const EmiOverviewRoute().push<void>(context),
      ),
      CategoryAboveUsual(
        :final name,
        :final iconKey,
        :final currentMinor,
        :final usualMinor,
      ) =>
        (
          iconForKey(iconKey),
          '$name is higher than usual',
          '${money(currentMinor)} so far this month. A whole month is usually '
              '${money(usualMinor)}.',
          () => const MonthlyComparisonRoute().push<void>(context),
        ),
      SubscriptionCost(:final count, :final yearlyMinor) => (
        Icons.subscriptions_outlined,
        'Review your $count subscriptions',
        'Together they cost about ${money(yearlyMinor)} a year. Stop the ones '
            'that you no longer use.',
        () => const RecurringExpensesRoute().push<void>(context),
      ),
      SmallReserve(months: final covered, :final missingMinor) => (
        Icons.shield_outlined,
        'Build a safety reserve',
        'Your balance covers about ${months(covered)}. Another '
            '${money(missingMinor)} would cover '
            '${FinancialAdvisor.reserveMonths} months.',
        () => const AccountsRoute().push<void>(context),
      ),
      GoodReserve(months: final covered) => (
        Icons.shield_outlined,
        'You have a good reserve',
        'Your balance covers about ${months(covered)}.',
        () => const AccountsRoute().push<void>(context),
      ),
    };

    return EntryTile(icon: icon, title: title, subtitle: message, onTap: onTap);
  }
}
