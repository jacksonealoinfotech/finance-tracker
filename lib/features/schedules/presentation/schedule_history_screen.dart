import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/presentation/bloc/schedule_history_cubit.dart';
import 'package:finanace_tracker/features/schedules/presentation/occurrence_tile.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Every payment of one EMI or recurring expense.
class ScheduleHistoryScreen extends StatelessWidget {
  const ScheduleHistoryScreen({required this.scheduleId, super.key});

  final String scheduleId;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'All payments',
      body: BlocProvider<ScheduleHistoryCubit>(
        create: (_) => getIt<ScheduleHistoryCubit>(param1: scheduleId),
        child: LoadView<ScheduleHistoryCubit, ScheduleHistory>(
          builder: (_, history) {
            final plan = history.plan;
            final done = [
              for (final item in history.items.reversed)
                if (!item.status.isOpen) item,
            ];
            final open = [
              for (final item in history.items)
                if (item.status.isOpen) item,
            ];
            final paidBefore = plan.schedule.installmentsPaidBefore;
            if (history.items.isEmpty) {
              return const EmptyView(
                icon: Icons.history_rounded,
                title: 'No payments yet',
              );
            }

            CardGroup group(String title, List<ScheduledOccurrence> items) =>
                CardGroup(
                  title: title,
                  children: [
                    for (final item in items)
                      OccurrenceTile(occurrence: item, plan: plan),
                    if (items == done && paidBefore > 0)
                      EntryTile(
                        icon: Icons.done_all_rounded,
                        title: '$paidBefore paid earlier',
                        subtitle: 'Before you added this loan',
                      ),
                  ],
                );

            return PageList(
              children: [
                if (done.isNotEmpty || paidBefore > 0) group('Done', done),
                if (open.isNotEmpty) group('To pay', open),
              ],
            );
          },
        ),
      ),
    );
  }
}
