import 'dart:async';

import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/insights/domain/entities/insights_report.dart';
import 'package:finanace_tracker/features/insights/domain/repositories/insights_repository.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// Figures for the insights pages.
@injectable
class InsightsCubit extends LoadCubit<InsightsReport> {
  InsightsCubit(this._insights, this._profiles) : super(_insights.changes);

  final InsightsRepository _insights;
  final ProfileRepository _profiles;
  String? _currencyCode;

  @override
  Future<Result<InsightsReport>> fetch() => _insights.getReport(
    today: CalendarDate.today(),
    preferredCurrency:
        (_profiles.getProfile()?.currency ?? AppCurrency.inr).code,
    currencyCode: _currencyCode,
  );

  void showCurrency(String currencyCode) {
    _currencyCode = currencyCode;
    unawaited(load());
  }
}
