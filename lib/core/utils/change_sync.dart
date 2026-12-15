import 'dart:async';

/// Runs a task after every change, one run at a time.
///
/// Changes during a run lead to one more run, never to two at once.
class ChangeSync {
  ChangeSync(this._task, {required this.onError});

  final Future<void> Function() _task;
  final void Function(Exception error, StackTrace stackTrace) onError;

  StreamSubscription<void>? _subscription;
  Future<void>? _running;
  bool _isOutdated = false;

  /// Runs the task now and after each of the [changes].
  void start(Stream<void> changes) {
    _subscription ??= changes.listen((_) => unawaited(run()));
    unawaited(run());
  }

  /// Completes when the task has seen everything up to this call.
  Future<void> run() {
    _isOutdated = true;
    return _running ??= _loop().whenComplete(() => _running = null);
  }

  Future<void> _loop() async {
    while (_isOutdated) {
      _isOutdated = false;
      try {
        await _task();
      } on Exception catch (error, stackTrace) {
        onError(error, stackTrace);
      }
    }
  }

  Future<void> dispose() async => _subscription?.cancel();
}
