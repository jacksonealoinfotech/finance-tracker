import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:flutter/material.dart';

/// Lets the user step through the months of [report]. Starts with this month.
class MonthPicker extends StatefulWidget {
  const MonthPicker({required this.report, required this.builder, super.key});

  final InsightsReport report;

  /// The content below for the chosen month.
  final List<Widget> Function(BuildContext context, MonthlySummary month)
  builder;

  @override
  State<MonthPicker> createState() => _MonthPickerState();
}

class _MonthPickerState extends State<MonthPicker> {
  /// `null` follows the current month.
  CalendarDate? _chosen;

  @override
  Widget build(BuildContext context) {
    final months = widget.report.months;
    final found = months.indexWhere((month) => month.month == _chosen);
    final index = found < 0 ? months.length - 1 : found;
    void show(int index) => setState(() => _chosen = months[index].month);

    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Previous month',
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: index == 0 ? null : () => show(index - 1),
            ),
            Expanded(
              child: Text(
                Formatters.formatMonth(months[index].month.toDateTime()),
                textAlign: TextAlign.center,
                style: context.text.titleMedium,
              ),
            ),
            IconButton(
              tooltip: 'Next month',
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: index == months.length - 1
                  ? null
                  : () => show(index + 1),
            ),
          ],
        ),
        ...widget.builder(context, months[index]),
      ],
    );
  }
}
