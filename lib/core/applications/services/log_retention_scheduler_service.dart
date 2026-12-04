import 'dart:async';

typedef RetentionCleanupCallback = Future<void> Function();
typedef RetentionErrorCallback = void Function(
  Object error,
  StackTrace stackTrace,
);

class LogRetentionSchedulerService {
  LogRetentionSchedulerService({
    required this._onCleanup,
    this.interval = const Duration(hours: 24),
    this._onError,
  }) {
    if (interval <= Duration.zero) {
      throw ArgumentError.value(
        interval,
        'interval',
        'Must be greater than zero.',
      );
    }
  }

  final RetentionCleanupCallback _onCleanup;
  final RetentionErrorCallback? _onError;
  final Duration interval;

  Timer? _timer;
  bool _isDisposed = false;
  bool _isRunning = false;

  void start() {
    if (_isDisposed || _timer != null) return;

    unawaited(_runCleanup());

    _timer = Timer.periodic(interval, (_) {
      if (!_isDisposed) {
        unawaited(_runCleanup());
      }
    });
  }

  Future<void> _runCleanup() async {
    if (_isDisposed || _isRunning) return;

    _isRunning = true;

    try {
      await _onCleanup();
    } catch (error, stackTrace) {
      try {
        _onError?.call(error, stackTrace);
      } catch (_) {
        // Error reporting must not break future scheduled cleanups.
      }
    } finally {
      _isRunning = false;
    }
  }

  void dispose() {
    if (_isDisposed) return;

    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
  }
}
