import 'package:finanace_tracker/features/schedules/presentation/schedule_labels.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/income/presentation/income_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finanace_tracker/features/income/presentation/bloc/income_plans_cubit.dart';

class IncomeSourcesScreen extends StatelessWidget {
  const IncomeSourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Income sources',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => const AddIncomeSourceRoute().push<void>(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Source'),
      ),
      body: BlocProvider<IncomePlansCubit>(
        create: (_) => getIt<IncomePlansCubit>(),
        child: LoadView<IncomePlansCubit, List<IncomePlan>>(
          builder: (context, plans) {
            if (plans.isEmpty) return const _NoSources();
            final visible = plans.where((plan) => plan.source.isActive);
            final hidden = plans.where((plan) => !plan.source.isActive);

            return PageList(
              hasFab: true,
              children: [
                if (visible.isNotEmpty)
                  CardGroup(
                    children: [
                      for (final plan in visible) _SourceTile(plan: plan),
                    ],
                  ),
                if (hidden.isNotEmpty)
                  CardGroup(
                    title: 'Hidden sources',
                    children: [
                      for (final plan in hidden) _SourceTile(plan: plan),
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

class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.plan});

  final IncomePlan plan;

  @override
  Widget build(BuildContext context) {
    final source = plan.source;
    final amount = source.defaultAmountMinor;

    return EntryTile(
      icon: source.type.icon,
      title: source.name,
      subtitle: [source.type.label, ?plan.schedule?.repeats].join(' • '),
      value: amount == null
          ? null
          : context.money(amount, currencyCode: plan.account?.currencyCode),
      onTap: () => IncomeSourceDetailsRoute(id: source.id).push<void>(context),
    );
  }
}

class _NoSources extends StatelessWidget {
  const _NoSources();

  @override
  Widget build(BuildContext context) {
    return PageList(
      hasFab: true,
      children: [
        const EmptyView(
          icon: Icons.work_outline_rounded,
          title: 'No income sources yet',
          message: 'What do you want to add first?',
        ),
        CardGroup(
          children: [
            for (final type in const [
              IncomeSourceType.salary,
              IncomeSourceType.project,
              IncomeSourceType.other,
            ])
              EntryTile(
                icon: type.icon,
                title: type.label,
                onTap: () =>
                    AddIncomeSourceRoute(type: type).push<void>(context),
              ),
          ],
        ),
      ],
    );
  }
}
