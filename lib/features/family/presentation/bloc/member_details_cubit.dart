import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/family/domain/repositories/family_repository.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// [totals] are those of this month, in the user's currency.
typedef MemberDetails = ({
  MemberTotals totals,
  CalendarDate today,
  String currencyCode,
  bool isInUse,
});

/// One family member, or the user with the id [selfMemberId].
@injectable
class MemberDetailsCubit extends LoadCubit<MemberDetails> {
  MemberDetailsCubit(this._family, this._profiles, @factoryParam this._id)
    : super(_family.changes);

  final FamilyRepository _family;
  final ProfileRepository _profiles;
  final String _id;

  @override
  Future<Result<MemberDetails>> fetch() async {
    // Reports a member that does not exist.
    if (_id != selfMemberId) {
      if (await _family.getMember(_id) case FailureResult(:final failure)) {
        return Result.failure(failure);
      }
    }
    final today = CalendarDate.today();
    final currencyCode =
        (_profiles.getProfile()?.currency ?? AppCurrency.inr).code;
    final totals = await _family.getTotals(
      from: CalendarDate(today.year, today.month, 1),
      to: CalendarDate(today.year, today.month + 1, 0),
      currencyCode: currencyCode,
    );
    final isInUse = _id == selfMemberId
        ? const Result.success(true)
        : await _family.isInUse(_id);

    return switch ((totals, isInUse)) {
      (Success(data: final people), Success(data: final isInUse)) =>
        Result.success((
          totals: people.firstWhere((person) => person.id == _id),
          today: today,
          currencyCode: currencyCode,
          isInUse: isInUse,
        )),
      (FailureResult(:final failure), _) ||
      (_, FailureResult(:final failure)) => Result.failure(failure),
    };
  }

  Future<Result<void>> setHidden({required bool isHidden}) =>
      _family.setMemberActive(_id, isActive: !isHidden);

  Future<Result<void>> delete() => finish(() => _family.deleteMember(_id));
}
