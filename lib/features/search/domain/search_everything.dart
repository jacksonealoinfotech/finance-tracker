import 'package:finanace_tracker/features/family/domain/repositories/family_repository.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/debts/domain/repositories/debt_repository.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/usecases/usecase.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/usecases/get_account_balances.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:injectable/injectable.dart';

/// A schedule with the records to show for it.
typedef ScheduleMatch = ({
  RecurringSchedule schedule,
  Account account,

  /// `null` when the schedule uses the default for its kind.
  TransactionCategory? category,
});

class SearchResults {
  const SearchResults({
    required this.query,
    this.transactions = const [],
    this.categories = const [],
    this.accounts = const [],
    this.schedules = const [],
    this.debts = const [],
    this.members = const [],
  });

  final String query;

  /// The newest ones only, at most [SearchEverything.transactionLimit].
  final List<TransactionEntry> transactions;
  final List<TransactionCategory> categories;
  final List<AccountBalance> accounts;
  final List<ScheduleMatch> schedules;
  final List<Debt> debts;
  final List<FamilyMember> members;

  bool get isEmpty =>
      transactions.isEmpty &&
      categories.isEmpty &&
      accounts.isEmpty &&
      schedules.isEmpty &&
      debts.isEmpty &&
      members.isEmpty;
}

/// Finds text in transactions, categories, accounts, schedules, borrowed money
/// and family members, hidden and stopped ones included. Ignores capitals.
@injectable
class SearchEverything implements UseCase<SearchResults, String> {
  const SearchEverything(
    this._transactions,
    this._categories,
    this._getBalances,
    this._schedules,
    this._debts,
    this._family,
  );

  static const transactionLimit = 50;

  final TransactionRepository _transactions;
  final CategoryRepository _categories;
  final GetAccountBalances _getBalances;
  final RecurringScheduleRepository _schedules;
  final DebtRepository _debts;
  final FamilyRepository _family;

  @override
  Future<Result<SearchResults>> call(String params) async {
    final query = params.trim();
    if (query.isEmpty) return const Result.success(SearchResults(query: ''));

    // There can be very many transactions, so the database searches them. The
    // others are short lists.
    final transactions = await _transactions.getTransactions(
      filter: TransactionFilter(searchText: query),
      page: const PageRequest(limit: transactionLimit),
    );
    final categories = await _categories.getCategories(includeInactive: true);
    final accounts = await _getBalances(const NoParams());
    final schedules = await _schedules.getSchedules(includeInactive: true);

    final debts = await _debts.getDebts();
    final members = await _family.getMembers(includeInactive: true);

    switch ((transactions, categories, accounts, schedules, debts, members)) {
      case (FailureResult(:final failure), _, _, _, _, _) ||
          (_, FailureResult(:final failure), _, _, _, _) ||
          (_, _, FailureResult(:final failure), _, _, _) ||
          (_, _, _, FailureResult(:final failure), _, _) ||
          (_, _, _, _, FailureResult(:final failure), _) ||
          (_, _, _, _, _, FailureResult(:final failure)):
        return Result.failure(failure);
      case (
        Success(data: final transactions),
        Success(data: final categories),
        Success(data: final accounts),
        Success(data: final schedules),
        Success(data: final debts),
        Success(data: final members),
      ):
        final text = query.toLowerCase();
        bool matches(List<String?> fields) =>
            fields.any((field) => field?.toLowerCase().contains(text) ?? false);

        final accountById = {
          for (final item in accounts) item.account.id: item.account,
        };
        final categoryById = {
          for (final category in categories) category.id: category,
        };
        final scheduleMatches = <ScheduleMatch>[
          for (final schedule in schedules)
            if (accountById[schedule.accountId] case final account?)
              (
                schedule: schedule,
                account: account,
                category: categoryById[schedule.categoryId],
              ),
        ];

        return Result.success(
          SearchResults(
            query: query,
            transactions: transactions,
            categories: [
              for (final category in categories)
                if (matches([category.name])) category,
            ],
            accounts: [
              for (final item in accounts)
                if (matches([
                  item.account.name,
                  item.account.institutionName,
                  item.account.lastFourDigits,
                  // `credit_card` is found as "credit card".
                  item.account.type.code.replaceAll('_', ' '),
                ]))
                  item,
            ],
            schedules: [
              for (final item in scheduleMatches)
                if (matches([
                  item.schedule.name,
                  item.schedule.lenderName,
                  item.schedule.notes,
                  if (item.schedule.category != ScheduleCategory.other)
                    item.schedule.category.code,
                  item.account.name,
                  item.category?.name,
                ]))
                  item,
            ],
            debts: [
              for (final debt in debts)
                if (matches([debt.lenderName, debt.memberName, debt.notes]))
                  debt,
            ],
            members: [
              for (final member in members)
                if (matches([member.name, member.relation.code])) member,
            ],
          ),
        );
    }
  }
}
