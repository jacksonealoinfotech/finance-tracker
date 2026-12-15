import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';

extension SavingsText on MonthlySummary {
  /// Whole percent, or a dash without income.
  String get savingsText => switch (savingsPercent) {
    final percent? => '${percent.round()}%',
    null => '–',
  };
}
