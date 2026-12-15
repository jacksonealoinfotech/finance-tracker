import 'dart:async';

import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/widgets/views/async_state_view.dart';
import 'package:finanace_tracker/features/shared/presentation/loading_skeleton.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Loads data at once, and again whenever the stored data changes. The state is
/// `null` until the first result.
abstract class LoadCubit<T> extends Cubit<Result<T>?> {
  LoadCubit(Stream<void> changes) : super(null) {
    _subscription = changes.listen((_) => load());
    unawaited(load());
  }

  late final StreamSubscription<void> _subscription;
  int _lastLoad = 0;
  bool _isFinishing = false;

  Future<Result<T>> fetch();

  /// Keeps showing the current data until the new data is there.
  Future<void> load() async {
    if (_isFinishing) return;
    final thisLoad = ++_lastLoad;
    final result = await fetch();
    // A newer load may have started in the meantime.
    if (!isClosed && thisLoad == _lastLoad) emit(result);
  }

  /// Runs the last [action] of a page, such as deleting its item. Stops
  /// reloading, because the page would change while it closes.
  @protected
  Future<Result<R>> finish<R>(Future<Result<R>> Function() action) async {
    _isFinishing = true;
    final result = await action();
    if (result.isFailure) _isFinishing = false;
    return result;
  }

  void retry() {
    emit(null);
    unawaited(load());
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}

/// Shows the loading, error or loaded state of a [LoadCubit].
class LoadView<C extends LoadCubit<T>, T> extends StatelessWidget {
  const LoadView({required this.builder, super.key});

  final Widget Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context) {
    final result = context.watch<C>().state;

    return AsyncStateView<T>(
      result: result,
      isLoading: result == null,
      loadingBuilder: (_) => const LoadingSkeleton(),
      onRetry: context.read<C>().retry,
      dataBuilder: builder,
    );
  }
}
