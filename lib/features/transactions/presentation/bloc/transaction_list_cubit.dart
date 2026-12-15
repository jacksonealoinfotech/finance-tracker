import 'dart:async';

import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:injectable/injectable.dart';

/// The transactions loaded so far, and the filter that they match.
typedef TransactionList = ({
  List<TransactionEntry> entries,
  TransactionFilter filter,
  bool hasMore,
});

/// Transaction history and search results, newest first.
@injectable
class TransactionListCubit extends LoadCubit<TransactionList> {
  TransactionListCubit(this._repository) : super(_repository.changes);

  static const _pageSize = 50;

  final TransactionRepository _repository;
  TransactionFilter _filter = const TransactionFilter();
  int _limit = _pageSize;

  @override
  Future<Result<TransactionList>> fetch() async {
    final filter = _filter;
    final limit = _limit;
    // One extra shows whether there are more.
    final result = await _repository.getTransactions(
      filter: filter,
      page: PageRequest(limit: limit + 1),
    );
    return result.map(
      (entries) => (
        entries: entries.take(limit).toList(),
        filter: filter,
        hasMore: entries.length > limit,
      ),
    );
  }

  void setFilter(TransactionFilter filter) {
    _filter = filter;
    _limit = _pageSize;
    unawaited(load());
  }

  /// Does nothing when everything is loaded or the next page is on its way.
  void loadMore() {
    if (state case Success(:final data)
        when data.hasMore && data.entries.length == _limit) {
      _limit += _pageSize;
      unawaited(load());
    }
  }
}
