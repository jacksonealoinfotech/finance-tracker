import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/presentation/bloc/upcoming_payments_cubit.dart';
import 'package:finanace_tracker/features/schedules/presentation/due_payment_tile.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Overdue, pending and upcoming payments, and when the user is reminded.
class UpcomingPaymentsScreen extends StatelessWidget {
  const UpcomingPaymentsScreen({super.key});

  static const int _pendingDays = UpcomingPaymentsCubit.pendingDays;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Upcoming payments',
      actions: [
        IconButton(
          tooltip: 'Reminder settings',
          icon: const Icon(Icons.tune_rounded),
          onPressed: () => const PreferencesRoute().push<void>(context),
        ),
      ],
      body: BlocProvider<UpcomingPaymentsCubit>(
        create: (_) => getIt<UpcomingPaymentsCubit>(),
        child: LoadView<UpcomingPaymentsCubit, UpcomingPayments>(
          builder: (context, data) {
            if (data.payments.isEmpty) {
              return const SingleChildScrollView(
                child: EmptyView(
                  icon: Icons.event_available_rounded,
                  title: 'Nothing is due',
                  message: 'EMIs and recurring expenses will appear here.',
                ),
              );
            }
            final overdue = data.overdue;
            final pending = data.pending;
            final upcoming = data.upcoming;

            return PageList(
              children: [
                for (final MapEntry(key: currency, value: total)
                    in data.payments.totalsByCurrency.entries)
                  SummaryCard(
                    label:
                        'To pay in the next '
                        '${UpcomingPaymentsCubit.daysAhead} days',
                    value: context.money(total, currencyCode: currency),
                    stats: [
                      for (final (label, payments) in [
                        ('Overdue', overdue),
                        ('Pending', pending),
                        ('Upcoming', upcoming),
                      ])
                        (
                          label,
                          context.money(
                            payments.totalsByCurrency[currency] ?? 0,
                            currencyCode: currency,
                          ),
                        ),
                    ],
                  ),
                if (!data.hasReminders)
                  CardGroup(
                    children: [
                      EntryTile(
                        icon: Icons.notifications_off_outlined,
                        title: 'Payment reminders are off',
                        subtitle: 'Tap to turn them on',
                        onTap: () =>
                            const PreferencesRoute().push<void>(context),
                      ),
                    ],
                  ),
                for (final (title, subtitle, payments) in [
                  ('Overdue payments', 'Not paid in time', overdue),
                  (
                    'Pending payments',
                    'Due in the next $_pendingDays days',
                    pending,
                  ),
                  (
                    'Upcoming payments',
                    'Due in ${_pendingDays + 1} to '
                        '${UpcomingPaymentsCubit.daysAhead} days',
                    upcoming,
                  ),
                ])
                  if (payments.isNotEmpty)
                    CardGroup(
                      title: title,
                      subtitle: subtitle,
                      children: [
                        for (final payment in payments)
                          DuePaymentTile(
                            payment: payment,
                            today: data.today,
                            showReminder: data.hasReminders,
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
