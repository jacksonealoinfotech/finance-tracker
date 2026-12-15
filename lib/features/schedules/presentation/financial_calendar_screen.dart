import 'package:finanace_tracker/core/widgets/glass/glass.dart';
import 'package:finanace_tracker/core/constants/app_durations.dart';
import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/schedules/presentation/bloc/calendar_cubit.dart';
import 'package:finanace_tracker/features/schedules/presentation/due_payment_tile.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_tile.dart';
import 'package:flutter/material.dart';

/// Month view with transactions, expected income, EMIs and recurring expenses.
class FinancialCalendarScreen extends StatelessWidget {
  const FinancialCalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Financial calendar',
      body: BlocProvider<CalendarCubit>(
        create: (_) => getIt<CalendarCubit>(),
        child: LoadView<CalendarCubit, CalendarMonth>(
          builder: (_, data) => _Calendar(data: data),
        ),
      ),
    );
  }
}

extension on CalendarMark {
  String get label => switch (this) {
    CalendarMark.transaction => 'Transaction',
    CalendarMark.income => 'Income due',
    CalendarMark.emi => 'EMI due',
    CalendarMark.recurring => 'Recurring due',
  };

  Color color(BuildContext context) => switch (this) {
    CalendarMark.transaction => context.colors.outline,
    CalendarMark.income => context.semanticColors.success,
    CalendarMark.emi => context.colors.error,
    CalendarMark.recurring => context.semanticColors.warning,
  };
}

class _Calendar extends StatefulWidget {
  const _Calendar({required this.data});

  final CalendarMonth data;

  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  final _today = CalendarDate.today();
  late CalendarDate _selected = _today;

  @override
  void didUpdateWidget(_Calendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final month = widget.data.month;
    if (month == oldWidget.data.month) return;
    // Another month is on screen, so select a day in it.
    final isCurrent = month.year == _today.year && month.month == _today.month;
    _selected = isCurrent ? _today : month;
  }

  @override
  Widget build(BuildContext context) {
    final month = widget.data.month;
    final blanks = month.weekday - DateTime.monday;
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final selectedText = context.date(_selected.toDateTime());
    final selected = widget.data.days[_selected];
    final due = selected?.payments ?? const [];
    final transactions = selected?.transactions ?? const [];

    return PageList(
      children: [
        GlassCard(
          child: Padding(
            padding: AppInsets.allSm,
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous month',
                      icon: const Icon(Icons.chevron_left_rounded),
                      onPressed: () =>
                          context.read<CalendarCubit>().moveMonth(-1),
                    ),
                    Expanded(
                      child: Text(
                        Formatters.formatMonth(month.toDateTime()),
                        textAlign: TextAlign.center,
                        style: context.text.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next month',
                      icon: const Icon(Icons.chevron_right_rounded),
                      onPressed: () =>
                          context.read<CalendarCubit>().moveMonth(1),
                    ),
                  ],
                ),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    for (final name in const [
                      'Mo',
                      'Tu',
                      'We',
                      'Th',
                      'Fr',
                      'Sa',
                      'Su',
                    ])
                      Center(child: Text(name, style: context.text.labelSmall)),
                    for (var i = 0; i < blanks; i++) const SizedBox.shrink(),
                    for (var day = 1; day <= days; day++)
                      _day(CalendarDate(month.year, month.month, day)),
                  ],
                ),
                Gap.v8,
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    for (final mark in CalendarMark.values)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _Dot(color: mark.color(context)),
                          Gap.h8,
                          Flexible(
                            child: Text(
                              mark.label,
                              style: context.text.labelSmall,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (selected == null)
          EmptyView(
            icon: Icons.event_available_rounded,
            title: 'Nothing on this day',
            message: 'No transactions or payments on $selectedText.',
          )
        else
          Text(selectedText, style: context.text.titleLarge),
        if (due.isNotEmpty)
          CardGroup(
            title: 'Due',
            children: [
              for (final payment in due)
                DuePaymentTile(payment: payment, today: _today),
            ],
          ),
        if (transactions.isNotEmpty)
          CardGroup(
            title: 'Transactions',
            children: [
              for (final entry in transactions)
                TransactionTile(entry: entry, showDate: false),
            ],
          ),
      ],
    );
  }

  Widget _day(CalendarDate date) {
    final isSelected = date == _selected;
    final marks = widget.data.days[date]?.marks ?? const {};
    final foreground = isSelected
        ? context.colors.onPrimary
        : context.colors.onSurface;

    return Semantics(
      button: true,
      selected: isSelected,
      label: [
        context.date(date.toDateTime()),
        for (final mark in marks) mark.label,
      ].join(', '),
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => setState(() => _selected = date),
        child: AnimatedContainer(
          duration: AppDurations.fast,
          margin: const EdgeInsets.all(AppSpacing.xxxs),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isSelected
                ? context.colors.primary
                : context.colors.primary.withValues(alpha: 0),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${date.day}',
                style: context.text.bodyMedium?.copyWith(color: foreground),
              ),
              SizedBox(
                height: 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 2,
                  children: [
                    for (final mark in CalendarMark.values)
                      if (marks.contains(mark))
                        _Dot(
                          color: isSelected ? foreground : mark.color(context),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}
