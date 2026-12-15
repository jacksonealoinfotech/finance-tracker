import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:finanace_tracker/features/insights/presentation/bloc/insights_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// A page about the [InsightsReport]: loads it, offers a choice of currencies
/// when there are several, and shows a message while there is no data.
class InsightsPage extends StatelessWidget {
  const InsightsPage({
    required this.title,
    required this.builder,
    super.key,
    this.isTab = false,
    this.footer = const [],
  });

  final String title;
  final bool isTab;

  /// The content, for a report that is not empty.
  final List<Widget> Function(BuildContext context, InsightsReport report)
  builder;

  /// Shown at the end, also without data.
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: title,
      isTab: isTab,
      body: BlocProvider<InsightsCubit>(
        create: (_) => getIt<InsightsCubit>(),
        child: LoadView<InsightsCubit, InsightsReport>(
          builder: (context, report) => PageList(
            children: [
              if (report.currencies.length > 1)
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final code in report.currencies)
                      ChoiceChip(
                        label: Text(code),
                        selected: code == report.currencyCode,
                        onSelected: (_) =>
                            context.read<InsightsCubit>().showCurrency(code),
                      ),
                  ],
                ),
              if (report.isEmpty)
                const EmptyView(
                  icon: Icons.insights_rounded,
                  title: 'No insights yet',
                  message: 'Add transactions to see where your money goes.',
                )
              else
                ...builder(context, report),
              ...footer,
            ],
          ),
        ),
      ),
    );
  }
}
