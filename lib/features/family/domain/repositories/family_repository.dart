import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';

/// The people whose money the user manages. The user is not one of them.
abstract interface class FamilyRepository {
  /// Emits when stored data may have changed, so that screens can reload.
  Stream<void> get changes;

  Future<Result<FamilyMember>> createMember(FamilyMemberDraft draft);

  Future<Result<FamilyMember>> updateMember(String id, FamilyMemberDraft draft);

  /// A hidden member can no longer be chosen; their records stay.
  Future<Result<void>> setMemberActive(String id, {required bool isActive});

  /// Deletes a member without records. Others can only be hidden.
  Future<Result<void>> deleteMember(String id);

  Future<Result<FamilyMember>> getMember(String id);

  Future<Result<List<FamilyMember>>> getMembers({bool includeInactive = false});

  /// Whether any record, even a deleted one, belongs to this member.
  Future<Result<bool>> isInUse(String id);

  /// Income and expenses of each person from the first to the last day, for
  /// accounts in one currency. The user comes first, then every member by
  /// name. Adds up to the totals of all transactions.
  Future<Result<List<MemberTotals>>> getTotals({
    required CalendarDate from,
    required CalendarDate to,
    required String currencyCode,
  });
}
