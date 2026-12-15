import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/features/debts/domain/repositories/debt_repository.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/family/domain/repositories/family_repository.dart';
import 'package:finanace_tracker/features/family/presentation/member_field.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// What the form needs. [debt] is the one to edit, if any. A new debt is in
/// the user's currency, and so are the [accounts].
typedef DebtFormData = ({
  Debt? debt,
  List<Account> accounts,
  List<FamilyMember> members,
});

@injectable
class DebtFormCubit extends LoadCubit<DebtFormData> {
  DebtFormCubit(
    this._debts,
    this._accounts,
    this._family,
    this._profiles,
    this._notifications,
    @factoryParam this._id,
  ) : super(_debts.changes);

  final DebtRepository _debts;
  final AccountRepository _accounts;
  final FamilyRepository _family;
  final ProfileRepository _profiles;
  final NotificationService _notifications;
  final String? _id;

  String get _currencyCode =>
      (_profiles.getProfile()?.currency ?? AppCurrency.inr).code;

  @override
  Future<Result<DebtFormData>> fetch() async {
    final debt = switch (_id) {
      final id? => await _debts.getDebt(id),
      null => const Result<Debt?>.success(null),
    };
    final accounts = await _accounts.getAccounts();
    final members = await _family.getMembers(includeInactive: true);

    return switch ((debt, accounts, members)) {
      (
        Success(data: final debt),
        Success(data: final accounts),
        Success(data: final members),
      ) =>
        Result.success((
          debt: debt,
          accounts: [
            for (final account in accounts)
              if (account.currencyCode == _currencyCode) account,
          ],
          members: members.selectable(debt?.memberId),
        )),
      (FailureResult(:final failure), _, _) ||
      (_, FailureResult(:final failure), _) ||
      (_, _, FailureResult(:final failure)) => Result.failure(failure),
    };
  }

  /// [receivedInAccountId] and [alreadyPaidMinor] are for a new debt only.
  /// Asks for permission to show notifications when there is a due date.
  Future<Result<Debt>> save(
    DebtDraft draft, {
    String? receivedInAccountId,
    int alreadyPaidMinor = 0,
  }) => finish(() async {
    final saved = await switch (_id) {
      final id? => _debts.updateDebt(id, draft),
      null => _debts.createDebt(
        draft,
        currencyCode: _currencyCode,
        receivedInAccountId: receivedInAccountId,
        alreadyPaidMinor: alreadyPaidMinor,
      ),
    };
    if (saved.isSuccess && draft.dueDate != null) {
      await _notifications.requestPermission();
    }
    return saved;
  });
}
