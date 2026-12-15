import 'dart:async';
import 'dart:ui';

import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/services/files/file_share_service.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/app_date_format.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/reports/domain/financial_report.dart';
import 'package:finanace_tracker/features/reports/domain/reports_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// The report of the chosen month or year. Starts with this month.
@injectable
class ReportsCubit extends LoadCubit<FinancialReport> {
  ReportsCubit(this._reports, this._profiles, this._files)
    : super(_reports.changes);

  final ReportsRepository _reports;
  final ProfileRepository _profiles;
  final FileShareService _files;

  late ReportPeriod _period = ReportPeriod.containing(
    ReportKind.monthly,
    CalendarDate.today(),
  );
  String? _currencyCode;

  @override
  Future<Result<FinancialReport>> fetch() => _reports.getReport(
    period: _period,
    today: CalendarDate.today(),
    preferredCurrency:
        (_profiles.getProfile()?.currency ?? AppCurrency.inr).code,
    currencyCode: _currencyCode,
  );

  void showPeriod(ReportPeriod period) {
    _period = period;
    unawaited(load());
  }

  /// Switches between the year and a month in it: the current month, or else
  /// the last one of that year.
  void showKind(ReportKind kind) {
    if (kind == _period.kind) return;
    final today = CalendarDate.today();
    final last = _period.last;
    showPeriod(ReportPeriod.containing(kind, last < today ? last : today));
  }

  void showCurrency(String currencyCode) {
    _currencyCode = currencyCode;
    unawaited(load());
  }

  /// Creates a file of [report] and opens the share sheet.
  Future<Result<void>> export(
    FinancialReport report,
    ReportFormat format, {
    required AppDateFormat dateFormat,
    Rect? origin,
  }) async {
    switch (await _reports.createFile(report, format, dateFormat: dateFormat)) {
      case FailureResult(:final failure):
        return Result.failure(failure);
      case Success(data: final file):
        return safeCall(
          () => _files.share(
            name: file.name,
            mimeType: file.mimeType,
            bytes: file.bytes,
            origin: origin,
          ),
        );
    }
  }
}
