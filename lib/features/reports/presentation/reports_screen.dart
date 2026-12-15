import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/chart_colors.dart';
import 'package:finanace_tracker/features/insights/presentation/widgets/share_list.dart';
import 'package:finanace_tracker/features/reports/domain/financial_report.dart';
import 'package:finanace_tracker/features/reports/domain/reports_repository.dart';
import 'package:finanace_tracker/features/reports/presentation/bloc/reports_cubit.dart';
import 'package:finanace_tracker/features/settings/presentation/bloc/preferences_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Monthly and yearly reports with category totals, and their export.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Reports and export',
      body: BlocProvider<ReportsCubit>(
        create: (_) => getIt<ReportsCubit>(),
        child: LoadView<ReportsCubit, FinancialReport>(
          builder: (_, report) => _Report(report: report),
        ),
      ),
    );
  }
}

class _Report extends StatelessWidget {
  const _Report({required this.report});

  final FinancialReport report;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReportsCubit>();
    final expenses = report.categories(TransactionType.expense);
    final income = report.categories(TransactionType.income);
    final memberExpenses = report.members(TransactionType.expense);
    final memberIncome = report.members(TransactionType.income);
    String money(int amount) =>
        context.money(amount, currencyCode: report.currencyCode);

    return PageList(
      children: [
        SegmentedButton<ReportKind>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: ReportKind.monthly, label: Text('Monthly')),
            ButtonSegment(value: ReportKind.yearly, label: Text('Yearly')),
          ],
          selected: {report.period.kind},
          onSelectionChanged: (kinds) => cubit.showKind(kinds.first),
        ),
        _PeriodPicker(report: report),
        if (report.currencies.length > 1)
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              for (final code in report.currencies)
                ChoiceChip(
                  label: Text(code),
                  selected: code == report.currencyCode,
                  onSelected: (_) => cubit.showCurrency(code),
                ),
            ],
          ),
        if (report.isEmpty)
          const EmptyView(
            icon: Icons.description_outlined,
            title: 'Nothing to report',
            message: 'There are no income or expenses in this period.',
          )
        else ...[
          SummaryCard(
            label: report.savedMinor < 0 ? 'Overspent' : 'Saved',
            value: money(report.savedMinor.abs()),
            stats: [
              ('Income', money(report.incomeMinor)),
              ('Expenses', money(report.expenseMinor)),
            ],
          ),
          CardGroup(
            title: 'Export this report',
            children: [
              for (final (format, icon, title, subtitle) in const [
                (
                  ReportFormat.pdf,
                  Icons.picture_as_pdf_outlined,
                  'PDF report',
                  'Summary and transactions, for printing',
                ),
                (
                  ReportFormat.transactionsCsv,
                  Icons.table_chart_outlined,
                  'Transactions as CSV',
                  'For Excel and Google Sheets',
                ),
                (
                  ReportFormat.categoriesCsv,
                  Icons.category_outlined,
                  'Category summary as CSV',
                  'Totals for each category',
                ),
              ])
                _ExportTile(
                  report: report,
                  format: format,
                  icon: icon,
                  title: title,
                  subtitle: subtitle,
                ),
            ],
          ),
          if (report.months.isNotEmpty)
            CardGroup(
              title: 'By month',
              children: [
                for (final month in report.months)
                  EntryTile(
                    icon: Icons.calendar_month_outlined,
                    title: Formatters.formatMonth(month.month.toDateTime()),
                    subtitle:
                        'Income ${money(month.incomeMinor)}\n'
                        'Expenses ${money(month.expenseMinor)}',
                    value: money(month.savedMinor),
                    valueColor: month.savedMinor < 0
                        ? context.colors.error
                        : context.semanticColors.success,
                    onTap: () => cubit.showPeriod(
                      ReportPeriod.containing(ReportKind.monthly, month.month),
                    ),
                  ),
              ],
            ),
          if (expenses.isNotEmpty)
            ShareList(
              title: 'Expenses by category',
              shares: expenses,
              color: context.expenseChartColor,
              currencyCode: report.currencyCode,
            ),
          if (income.isNotEmpty)
            ShareList(
              title: 'Income by category',
              shares: income,
              color: context.incomeChartColor,
              currencyCode: report.currencyCode,
            ),
          if (memberExpenses.isNotEmpty)
            ShareList(
              title: 'Expenses by family member',
              shares: memberExpenses,
              color: context.expenseChartColor,
              currencyCode: report.currencyCode,
            ),
          if (memberIncome.isNotEmpty)
            ShareList(
              title: 'Income by family member',
              shares: memberIncome,
              color: context.incomeChartColor,
              currencyCode: report.currencyCode,
            ),
        ],
      ],
    );
  }
}

class _PeriodPicker extends StatelessWidget {
  const _PeriodPicker({required this.report});

  final FinancialReport report;

  @override
  Widget build(BuildContext context) {
    final period = report.period;
    final unit = period.isMonthly ? 'month' : 'year';
    void move(int by) =>
        context.read<ReportsCubit>().showPeriod(period.moved(by));

    return Row(
      children: [
        IconButton(
          tooltip: 'Previous $unit',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: report.hasPrevious ? () => move(-1) : null,
        ),
        Expanded(
          child: Text(
            period.isMonthly
                ? Formatters.formatMonth(period.first.toDateTime())
                : '${period.first.year}',
            textAlign: TextAlign.center,
            style: context.text.titleMedium,
          ),
        ),
        IconButton(
          tooltip: 'Next $unit',
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: report.hasNext ? () => move(1) : null,
        ),
      ],
    );
  }
}

/// Creates a file and opens the share sheet. Ignores taps while it is busy.
class _ExportTile extends StatefulWidget {
  const _ExportTile({
    required this.report,
    required this.format,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final FinancialReport report;
  final ReportFormat format;
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  State<_ExportTile> createState() => _ExportTileState();
}

class _ExportTileState extends State<_ExportTile> {
  bool _isBusy = false;

  Future<void> _export() async {
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    setState(() => _isBusy = true);
    final result = await context.read<ReportsCubit>().export(
      widget.report,
      widget.format,
      dateFormat: context.read<PreferencesCubit>().state.dateFormat,
      origin: origin,
    );
    if (mounted) setState(() => _isBusy = false);
    if (result case FailureResult(:final failure)) {
      MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return EntryTile(
      icon: widget.icon,
      title: widget.title,
      subtitle: _isBusy ? 'Creating the file…' : widget.subtitle,
      onTap: _isBusy ? null : _export,
    );
  }
}
