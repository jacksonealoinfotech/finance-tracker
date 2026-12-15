import 'package:finanace_tracker/features/family/presentation/member_field.dart';
import 'package:finanace_tracker/features/family/domain/repositories/family_repository.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/expense_plan.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// What the forms for EMIs and recurring expenses need. [plan] is the one to
/// edit, if any.
typedef ExpenseFormData = ({
  ExpensePlan? plan,
  List<Account> accounts,
  List<TransactionCategory> categories,
  List<FamilyMember> members,
});

@injectable
class ExpenseFormCubit extends LoadCubit<ExpenseFormData> {
  ExpenseFormCubit(
    this._schedules,
    this._accounts,
    this._categories,
    this._family,
    this._notifications,
    @factoryParam this._id,
  ) : super(_schedules.changes);

  final RecurringScheduleRepository _schedules;
  final AccountRepository _accounts;
  final CategoryRepository _categories;
  final FamilyRepository _family;
  final NotificationService _notifications;
  final String? _id;

  @override
  Future<Result<ExpenseFormData>> fetch() async {
    final plan = switch (_id) {
      final id? => await _schedules.getExpensePlan(id),
      null => const Result<ExpensePlan?>.success(null),
    };
    final accounts = await _accounts.getAccounts(includeInactive: true);
    final categories = await _categories.getCategories(
      type: CategoryType.expense,
      includeInactive: true,
    );

    final members = await _family.getMembers(includeInactive: true);

    return switch ((plan, accounts, categories, members)) {
      (
        Success(data: final plan),
        Success(data: final accounts),
        Success(data: final categories),
        Success(data: final members),
      ) =>
        Result.success((
          plan: plan,
          // Hidden ones stay available to the expense that uses them.
          accounts: [
            for (final account in accounts)
              if (account.isActive || account.id == plan?.account.id) account,
          ],
          categories: [
            for (final category in categories)
              if (category.isActive ||
                  category.id == plan?.transactionCategory.id)
                category,
          ],
          members: members.selectable(plan?.schedule.memberId),
        )),
      (FailureResult(:final failure), _, _, _) ||
      (_, FailureResult(:final failure), _, _) ||
      (_, _, FailureResult(:final failure), _) ||
      (_, _, _, FailureResult(:final failure)) => Result.failure(failure),
    };
  }

  /// Saves the expense and its payments. Asks for permission to show
  /// notifications when it has a reminder.
  Future<Result<RecurringSchedule>> save(RecurringScheduleDraft draft) =>
      finish(() async {
        final saved = await switch (_id) {
          final id? => _schedules.updateSchedule(id, draft),
          null => _schedules.createSchedule(draft),
        };
        if (saved.isSuccess && draft.reminderEnabled) {
          await _notifications.requestPermission();
        }
        return saved;
      });
}
