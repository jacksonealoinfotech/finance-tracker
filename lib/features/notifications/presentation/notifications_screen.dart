import 'package:finanace_tracker/features/debts/presentation/debt_tile.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/budgets/presentation/budget_labels.dart';
import 'package:finanace_tracker/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:finanace_tracker/features/schedules/presentation/due_payment_tile.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Payments and budgets that need attention. Confirming or skipping a payment
/// removes it.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Notifications',
      actions: [
        IconButton(
          tooltip: 'Reminder settings',
          icon: const Icon(Icons.tune_rounded),
          onPressed: () => const PreferencesRoute().push<void>(context),
        ),
      ],
      body: BlocProvider<NotificationsCubit>(
        create: (_) => getIt<NotificationsCubit>(),
        child: LoadView<NotificationsCubit, Reminders>(
          builder: (_, data) =>
              data.payments.isEmpty &&
                  data.budgets.isEmpty &&
                  data.debts.isEmpty
              ? const EmptyView(
                  icon: Icons.notifications_none_rounded,
                  title: 'You are all caught up',
                  message:
                      'Payments that are due soon and budgets close to their '
                      'limit will appear here.',
                )
              : PageList(
                  children: [
                    if (data.payments.isNotEmpty)
                      CardGroup(
                        title: 'Payments',
                        subtitle: 'Tap to confirm or skip',
                        children: [
                          for (final payment in data.payments)
                            DuePaymentTile(payment: payment, today: data.today),
                        ],
                      ),
                    if (data.debts.isNotEmpty)
                      CardGroup(
                        title: 'Borrowed money',
                        subtitle: 'To pay back soon',
                        children: [
                          for (final debt in data.debts) DebtTile(debt: debt),
                        ],
                      ),
                    if (data.budgets.isNotEmpty)
                      CardGroup(
                        title: 'Budgets this month',
                        children: [
                          for (final item in data.budgets)
                            _BudgetTile(item: item),
                        ],
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _BudgetTile extends StatelessWidget {
  const _BudgetTile({required this.item});

  final BudgetProgress item;

  @override
  Widget build(BuildContext context) {
    return EntryTile(
      icon: iconForKey(item.categoryIcon ?? 'wallet'),
      title: item.title,
      subtitle: item.status(context),
      value: '${(item.progress * 100).floor()}%',
      valueColor: item.isOverLimit ? context.colors.error : null,
      onTap: () => const BudgetsRoute().push<void>(context),
    );
  }
}
