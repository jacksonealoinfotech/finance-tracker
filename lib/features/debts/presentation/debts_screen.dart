import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/widgets/display/common_components.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/features/debts/presentation/bloc/debts_cubit.dart';
import 'package:finanace_tracker/features/debts/presentation/debt_tile.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Everything that was borrowed, and how much of it is still to pay.
class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Borrowed money',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => const AddDebtRoute().push<void>(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Debt'),
      ),
      body: BlocProvider<DebtsCubit>(
        create: (_) => getIt<DebtsCubit>(),
        child: LoadView<DebtsCubit, List<Debt>>(
          builder: (context, debts) {
            if (debts.isEmpty) {
              return const SingleChildScrollView(
                child: EmptyView(
                  icon: Icons.handshake_outlined,
                  title: 'No borrowed money',
                  message:
                      'Add what you borrowed, then record each payment to see '
                      'how much is still pending.',
                ),
              );
            }
            final unpaid = debts.where((debt) => !debt.isPaid).toList();
            final paid = debts.where((debt) => debt.isPaid).toList();

            return PageList(
              hasFab: true,
              children: [
                for (final MapEntry(key: currencyCode, value: total)
                    in unpaid.totalsByCurrency.entries)
                  SummaryCard(
                    label: 'Left to pay',
                    value: context.money(
                      total.remaining,
                      currencyCode: currencyCode,
                    ),
                    stats: [
                      (
                        'Borrowed',
                        context.money(total.amount, currencyCode: currencyCode),
                      ),
                      (
                        'Paid',
                        context.money(total.paid, currencyCode: currencyCode),
                      ),
                    ],
                  ),
                for (final debt in unpaid) _DebtCard(debt: debt),
                if (paid.isNotEmpty) const SectionHeader(title: 'Paid back'),
                for (final debt in paid) _DebtCard(debt: debt),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DebtCard extends StatelessWidget {
  const _DebtCard({required this.debt});

  final Debt debt;

  @override
  Widget build(BuildContext context) {
    String money(int amount) =>
        context.money(amount, currencyCode: debt.currencyCode);

    return ProgressCard(
      icon: Icons.handshake_outlined,
      title: debt.lenderName,
      progress: debt.progress,
      isWarning: debt.isOverdue(CalendarDate.today()),
      caption: [
        '${money(debt.paidMinor)} of ${money(debt.amountMinor)} paid',
        if (!debt.isPaid) '${money(debt.remainingMinor)} pending',
        if ([?debt.dueText(context), ?debt.memberName].join(' • ')
            case final details when details.isNotEmpty)
          details,
      ].join('\n'),
      onTap: () => DebtDetailsRoute(id: debt.id).push<void>(context),
    );
  }
}
