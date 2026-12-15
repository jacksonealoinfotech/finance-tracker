import 'package:finanace_tracker/features/family/presentation/member_field.dart';
import 'package:finanace_tracker/features/family/domain/repositories/family_repository.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/income/domain/repositories/income_source_repository.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/usecases/usecase.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/usecases/get_account_balances.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:injectable/injectable.dart';

/// What the form needs. [entry] is the transaction to edit, if any.
typedef TransactionFormData = ({
  TransactionEntry? entry,
  List<Account> accounts,

  /// The balance now of each of the [accounts].
  List<AccountBalance> balances,
  List<TransactionCategory> categories,
  List<IncomeSource> sources,
  List<FamilyMember> members,
});

@injectable
class TransactionFormCubit extends LoadCubit<TransactionFormData> {
  TransactionFormCubit(
    this._transactions,
    this._getBalances,
    this._categories,
    this._sources,
    this._family,
    @factoryParam this._id,
  ) : super(_transactions.changes);

  final TransactionRepository _transactions;
  final GetAccountBalances _getBalances;
  final CategoryRepository _categories;
  final IncomeSourceRepository _sources;
  final FamilyRepository _family;
  final String? _id;

  @override
  Future<Result<TransactionFormData>> fetch() async {
    final entry = switch (_id) {
      final id? => await _transactions.getTransaction(id),
      null => const Result<TransactionEntry?>.success(null),
    };
    final balances = await _getBalances(const NoParams());
    final categories = await _categories.getCategories(includeInactive: true);

    final sources = await _sources.getSources(includeInactive: true);

    final members = await _family.getMembers(includeInactive: true);

    return switch ((entry, balances, categories, sources, members)) {
      (
        Success(data: final entry),
        Success(data: final allBalances),
        Success(data: final categories),
        Success(data: final sources),
        Success(data: final members),
      ) =>
        _formData(entry, allBalances, categories, sources, members),
      (FailureResult(:final failure), _, _, _, _) ||
      (_, FailureResult(:final failure), _, _, _) ||
      (_, _, FailureResult(:final failure), _, _) ||
      (_, _, _, FailureResult(:final failure), _) ||
      (_, _, _, _, FailureResult(:final failure)) => Result.failure(failure),
    };
  }

  static Result<TransactionFormData> _formData(
    TransactionEntry? entry,
    List<AccountBalance> allBalances,
    List<TransactionCategory> categories,
    List<IncomeSource> sources,
    List<FamilyMember> members,
  ) {
    // Hidden ones stay available to the transaction that uses them.
    final balances = [
      for (final item in allBalances)
        if (item.account.isActive ||
            item.account.id == entry?.transaction.accountId ||
            item.account.id == entry?.toAccountId)
          item,
    ];
    return Result.success((
      entry: entry,
      accounts: [for (final item in balances) item.account],
      balances: balances,
      categories: [
        for (final category in categories)
          if (category.isActive || category.id == entry?.transaction.categoryId)
            category,
      ],
      sources: [
        for (final source in sources)
          if (source.isActive || source.id == entry?.transaction.incomeSourceId)
            source,
      ],
      members: members.selectable(entry?.transaction.memberId),
    ));
  }

  Future<Result<Object?>> save(TransactionDraft draft) => finish(
    () => switch (_id) {
      final id? => _transactions.updateTransaction(id, draft),
      null => _transactions.createTransaction(draft),
    },
  );

  /// [groupId] is the transfer to change, or `null` for a new one.
  Future<Result<Object?>> saveTransfer(TransferDraft draft, String? groupId) =>
      finish(
        () => groupId == null
            ? _transactions.createTransfer(draft)
            : _transactions.updateTransfer(groupId, draft),
      );
}
