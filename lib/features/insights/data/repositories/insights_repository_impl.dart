import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/insights/data/datasources/insights_local_data_source.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:finanace_tracker/features/insights/domain/repositories/insights_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: InsightsRepository)
class InsightsRepositoryImpl implements InsightsRepository {
  InsightsRepositoryImpl(this._database, this._insights);

  final AppDatabase _database;
  final InsightsLocalDataSource _insights;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<InsightsReport>> getReport({
    required CalendarDate today,
    required String preferredCurrency,
    String? currencyCode,
  }) => databaseCall(() async {
    final db = await _database.connection;
    final firstDays = await _insights.firstDays(db);
    final currency =
        currencyCode ??
        (firstDays.isEmpty || firstDays.containsKey(preferredCurrency)
            ? preferredCurrency
            : firstDays.keys.first);

    return InsightsReport(
      today: today,
      currencyCode: currency,
      currencies: firstDays.keys.toList(),
      firstDay: firstDays[currency],
      records: await _insights.dailyRecords(
        db,
        from: InsightsReport.firstMonth(today),
        to: CalendarDate(today.year, today.month + 1, 0),
        currencyCode: currency,
      ),
    );
  });
}
