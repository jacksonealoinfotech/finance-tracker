import 'package:finanace_tracker/features/family/presentation/member_field.dart';
import 'package:finanace_tracker/features/family/domain/repositories/family_repository.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/income/domain/repositories/income_source_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// What the form needs. [plan] is the source to edit, if any.
typedef IncomeSourceFormData = ({
  IncomePlan? plan,
  List<Account> accounts,
  List<FamilyMember> members,
});

@injectable
class IncomeSourceFormCubit extends LoadCubit<IncomeSourceFormData> {
  IncomeSourceFormCubit(
    this._sources,
    this._accounts,
    this._family,
    this._notifications,
    @factoryParam this._id,
  ) : super(_sources.changes);

  final IncomeSourceRepository _sources;
  final AccountRepository _accounts;
  final FamilyRepository _family;
  final NotificationService _notifications;
  final String? _id;

  @override
  Future<Result<IncomeSourceFormData>> fetch() async {
    final plan = switch (_id) {
      final id? => await _sources.getPlan(id),
      null => const Result<IncomePlan?>.success(null),
    };
    final accounts = await _accounts.getAccounts(includeInactive: true);

    final members = await _family.getMembers(includeInactive: true);

    return switch ((plan, accounts, members)) {
      (
        Success(data: final plan),
        Success(data: final accounts),
        Success(data: final members),
      ) =>
        Result.success((
          plan: plan,
          accounts: [
            for (final account in accounts)
              if (account.isActive || account.id == plan?.source.accountId)
                account,
          ],
          members: members.selectable(plan?.source.memberId),
        )),
      (FailureResult(:final failure), _, _) ||
      (_, FailureResult(:final failure), _) ||
      (_, _, FailureResult(:final failure)) => Result.failure(failure),
    };
  }

  /// Saves the source and what is expected from it. Asks for permission to
  /// show notifications when it has a reminder.
  Future<Result<IncomeSource>> save(
    IncomeSourceDraft draft,
    IncomeScheduleDraft? schedule,
  ) => finish(() async {
    final saved = await switch (_id) {
      final id? => _sources.updateSource(id, draft, schedule: schedule),
      null => _sources.createSource(draft, schedule: schedule),
    };
    if (saved.isSuccess && (schedule?.hasReminder ?? false)) {
      await _notifications.requestPermission();
    }
    return saved;
  });
}
