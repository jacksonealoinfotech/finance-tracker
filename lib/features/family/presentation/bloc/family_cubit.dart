import 'dart:async';

import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/family/domain/repositories/family_repository.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// [month] is its first day. [people] starts with the user.
typedef FamilyMonth = ({
  CalendarDate month,
  String currencyCode,
  List<MemberTotals> people,
});

/// Income and expenses of everyone in one month, in the user's currency.
@injectable
class FamilyCubit extends LoadCubit<FamilyMonth> {
  FamilyCubit(this._family, this._profiles) : super(_family.changes);

  final FamilyRepository _family;
  final ProfileRepository _profiles;
  late CalendarDate _month = _monthOf(CalendarDate.today());

  static CalendarDate _monthOf(CalendarDate date) =>
      CalendarDate(date.year, date.month, 1);

  @override
  Future<Result<FamilyMonth>> fetch() async {
    final month = _month;
    final currencyCode =
        (_profiles.getProfile()?.currency ?? AppCurrency.inr).code;
    final totals = await _family.getTotals(
      from: month,
      to: CalendarDate(month.year, month.month + 1, 0),
      currencyCode: currencyCode,
    );
    return totals.map(
      (people) => (month: month, currencyCode: currencyCode, people: people),
    );
  }

  void moveMonth(int by) {
    _month = CalendarDate(_month.year, _month.month + by, 1);
    unawaited(load());
  }
}
