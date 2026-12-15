import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/income/presentation/income_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finanace_tracker/features/income/presentation/bloc/income_overview_cubit.dart';
import 'package:finanace_tracker/features/schedules/presentation/due_payment_tile.dart';

/// This month's income: received, and still expected.
class IncomeOverviewScreen extends StatelessWidget {
  const IncomeOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Income',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => const AddIncomeSourceRoute().push<void>(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Source'),
      ),
      body: BlocProvider<IncomeOverviewCubit>(
        create: (_) => getIt<IncomeOverviewCubit>(),
        child: LoadView<IncomeOverviewCubit, IncomeOverview>(
          builder: (context, overview) {
            int expectedIn(String currencyCode) => overview.expected
                .where((income) => income.currencyCode == currencyCode)
                .fold(
                  0,
                  (sum, income) => sum + income.occurrence.expectedAmountMinor,
                );
            final month = Formatters.formatMonth(overview.today.toDateTime());

            return PageList(
              hasFab: true,
              children: [
                if (overview.receivedByCurrency.isEmpty)
                  SummaryCard(
                    label: 'Received in $month',
                    value: context.money(0),
                  ),
                for (final MapEntry(key: currency, value: received)
                    in overview.receivedByCurrency.entries)
                  SummaryCard(
                    label: 'Received in $month',
                    value: context.money(received, currencyCode: currency),
                    stats: [
                      (
                        'Still expected',
                        context.money(
                          expectedIn(currency),
                          currencyCode: currency,
                        ),
                      ),
                    ],
                  ),
                if (overview.expected.isNotEmpty)
                  CardGroup(
                    title: 'Income to confirm',
                    subtitle: 'Tap when the money has arrived',
                    children: [
                      for (final income in overview.expected)
                        DuePaymentTile(payment: income, today: overview.today),
                    ],
                  ),
                CardGroup(
                  title: 'Manage',
                  children: [
                    EntryTile(
                      icon: IncomeSourceType.salary.icon,
                      title: 'Salary schedule',
                      subtitle: 'Pay days and confirmation',
                      onTap: () =>
                          const SalaryScheduleRoute().push<void>(context),
                    ),
                    EntryTile(
                      icon: IncomeSourceType.project.icon,
                      title: 'Income sources',
                      subtitle: 'Salary, projects and other income',
                      onTap: () =>
                          const IncomeSourcesRoute().push<void>(context),
                    ),
                    EntryTile(
                      icon: Icons.history_rounded,
                      title: 'Income history',
                      subtitle: 'Money you have received',
                      onTap: () =>
                          const IncomeHistoryRoute().push<void>(context),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
