import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';

abstract interface class InsightsRepository {
  /// Emits after every saved change.
  Stream<void> get changes;

  /// Recorded income and expenses of the last months, without transfers and
  /// payments that are not confirmed.
  ///
  /// Uses [currencyCode], or else [preferredCurrency] if it has transactions,
  /// or else a currency that does.
  Future<Result<InsightsReport>> getReport({
    required CalendarDate today,
    required String preferredCurrency,
    String? currencyCode,
  });
}
