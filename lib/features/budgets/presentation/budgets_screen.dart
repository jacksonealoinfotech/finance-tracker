import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/widgets/display/common_components.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/budgets/presentation/bloc/budgets_cubit.dart';
import 'package:finanace_tracker/features/budgets/presentation/budget_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// This month's spending against the monthly budget and the category limits.
class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Budgets',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => const AddBudgetRoute().push<void>(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Budget'),
      ),
      body: BlocProvider<BudgetsCubit>(
        create: (_) => getIt<BudgetsCubit>(),
        child: LoadView<BudgetsCubit, MonthlyBudgets>(
          builder: (context, data) {
            if (data.items.isEmpty) {
              return const SingleChildScrollView(
                child: EmptyView(
                  icon: Icons.pie_chart_outline_rounded,
                  title: 'No budgets yet',
                  message:
                      'Set a monthly limit for all spending or for one '
                      'category.',
                ),
              );
            }
            final overall = data.items.where(
              (item) => item.budget.categoryId == null,
            );
            final categories = data.items.where(
              (item) => item.budget.categoryId != null,
            );

            return PageList(
              hasFab: true,
              children: [
                SectionHeader(
                  title: Formatters.formatMonth(data.month.toDateTime()),
                  subtitle: 'Spending from ${data.currencyCode} accounts',
                ),
                for (final item in overall) _BudgetCard(item: item),
                if (categories.isNotEmpty)
                  const SectionHeader(title: 'Category limits'),
                for (final item in categories) _BudgetCard(item: item),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.item});

  final BudgetProgress item;

  @override
  Widget build(BuildContext context) {
    return ProgressCard(
      icon: iconForKey(item.categoryIcon ?? 'wallet'),
      title: item.title,
      progress: item.progress,
      isWarning: item.isOverLimit || item.isNearLimit,
      caption:
          '${context.money(item.spentMinor)} of '
          '${context.money(item.budget.amountMinor)}\n${item.status(context)}',
      onTap: () => EditBudgetRoute(id: item.budget.id).push<void>(context),
    );
  }
}
