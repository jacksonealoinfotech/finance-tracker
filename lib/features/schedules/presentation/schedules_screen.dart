import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/presentation/bloc/upcoming_payments_cubit.dart';
import 'package:finanace_tracker/features/schedules/presentation/due_payment_tile.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';

/// Schedules tab: what is due next, and links to everything scheduled.
class SchedulesScreen extends StatelessWidget {
  const SchedulesScreen({super.key});

  static const _label =
      'To pay in the next ${UpcomingPaymentsCubit.daysAhead} days';

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Schedules',
      isTab: true,
      actions: [
        IconButton(
          tooltip: 'Calendar',
          icon: const Icon(Icons.calendar_month_outlined),
          onPressed: () => const FinancialCalendarRoute().push<void>(context),
        ),
      ],
      body: BlocProvider<UpcomingPaymentsCubit>(
        create: (_) => getIt<UpcomingPaymentsCubit>(),
        child: LoadView<UpcomingPaymentsCubit, UpcomingPayments>(
          builder: (context, data) => PageList(
            children: [
              if (data.payments.isEmpty)
                SummaryCard(label: _label, value: context.money(0)),
              for (final MapEntry(key: currencyCode, value: total)
                  in data.payments.totalsByCurrency.entries)
                SummaryCard(
                  label: _label,
                  value: context.money(total, currencyCode: currencyCode),
                ),
              if (data.payments.isNotEmpty)
                CardGroup(
                  title: 'Due next',
                  actionText: 'See all',
                  onAction: () =>
                      const UpcomingPaymentsRoute().push<void>(context),
                  children: [
                    for (final payment in data.payments.take(3))
                      DuePaymentTile(payment: payment, today: data.today),
                  ],
                ),
              CardGroup(
                title: 'Manage',
                children: [
                  EntryTile(
                    icon: Icons.account_balance_outlined,
                    title: 'EMIs',
                    subtitle: 'Loans and installments',
                    onTap: () => const EmiOverviewRoute().push<void>(context),
                  ),
                  EntryTile(
                    icon: Icons.handshake_outlined,
                    title: 'Borrowed money',
                    subtitle: 'What you paid back and still owe',
                    onTap: () => const DebtsRoute().push<void>(context),
                  ),
                  EntryTile(
                    icon: Icons.event_repeat_rounded,
                    title: 'Recurring expenses',
                    subtitle: 'Rent, bills and subscriptions',
                    onTap: () =>
                        const RecurringExpensesRoute().push<void>(context),
                  ),
                  EntryTile(
                    icon: Icons.work_outline_rounded,
                    title: 'Salary schedule',
                    subtitle: 'Next pay days',
                    onTap: () =>
                        const SalaryScheduleRoute().push<void>(context),
                  ),
                  EntryTile(
                    icon: Icons.calendar_month_outlined,
                    title: 'Financial calendar',
                    subtitle: 'Everything by date',
                    onTap: () =>
                        const FinancialCalendarRoute().push<void>(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
