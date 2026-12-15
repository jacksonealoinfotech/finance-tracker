import 'dart:async';

import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/search/domain/search_everything.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class SearchCubit extends LoadCubit<SearchResults> {
  SearchCubit(TransactionRepository transactions, this._search)
    : super(transactions.changes);

  final SearchEverything _search;
  String _query = '';

  @override
  Future<Result<SearchResults>> fetch() => _search(_query);

  void search(String query) {
    if (query == _query) return;
    _query = query;
    unawaited(load());
  }
}
