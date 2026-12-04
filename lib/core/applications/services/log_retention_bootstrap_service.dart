import 'dart:async';

import 'package:logger/core/applications/services/app_logger_service.dart';
import 'package:logger/core/applications/services/log_retention_scheduler_service.dart';
import 'package:logger/core/applications/services/log_retention_service.dart';

class LogRetentionBootstrapService {
  LogRetentionBootstrapService({
    required this._retentionService,
    required this._logger,
    Duration interval = const Duration(hours: 24),
  }) {
    _scheduler = LogRetentionSchedulerService(
      interval: interval,
      onCleanup: _runCleanup,
    );
  }

  final LogRetentionService _retentionService;
  final AppLoggerService _logger;

  late final LogRetentionSchedulerService _scheduler;

  bool _started = false;
  bool _isDisposed = false;

  void start() {
    if (_started || _isDisposed) return;

    _started = true;
    _scheduler.start();

    _logger.info('Log retention scheduler started', tag: 'Retention');
  }

  /// Requests cleanup when the application returns to the foreground.
  void onAppResumed() {
    if (!_started || _isDisposed) return;

    unawaited(_runCleanup());
  }

  Future<void> _runCleanup() async {
    if (_isDisposed) return;

    try {
      final deletedCount = await _retentionService.cleanup();

      if (_isDisposed) return;

      if (deletedCount > 0) {
        _logger.info(
          'Removed $deletedCount expired log entries',
          tag: 'Retention',
        );
      }
    } catch (error, stackTrace) {
      if (_isDisposed) return;

      _logger.error(
        'Log retention cleanup failed',
        tag: 'Retention',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void dispose() {
    if (_isDisposed) return;

    _isDisposed = true;
    _scheduler.dispose();
  }
}
