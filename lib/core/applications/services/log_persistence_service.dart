import 'dart:async';
import 'dart:collection';

import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';
import 'package:logger/core/logging/domain/repositories/log_repository.dart';

class LogPersistenceService {
  LogPersistenceService({
    required this.loggerStream,
    required this.repository,
    this.batchSize = 100,
    this.maxPendingEntries = 5000,
    this.flushInterval = const Duration(seconds: 2),
  }) : assert(batchSize > 0),
       assert(maxPendingEntries >= batchSize),
       assert(flushInterval > Duration.zero) {
    _subscription = loggerStream.listen(
      _enqueue,
      onError: (Object error, StackTrace stackTrace) {
        lastError = error;
        lastStackTrace = stackTrace;
      },
    );

    _timer = Timer.periodic(flushInterval, (_) => unawaited(flush()));
  }

  final Stream<LogEntryEntities> loggerStream;
  final LogRepository repository;

  final int batchSize;
  final int maxPendingEntries;
  final Duration flushInterval;

  final Queue<LogEntryEntities> _pending = Queue();

  late final StreamSubscription<LogEntryEntities> _subscription;
  late final Timer _timer;

  Future<void>? _flushFuture;
  Future<void>? _disposeFuture;

  bool _disposed = false;

  int droppedEntries = 0;
  int failedFlushes = 0;

  Object? lastError;
  StackTrace? lastStackTrace;

  int get pendingEntries => _pending.length;

  void _enqueue(LogEntryEntities entry) {
    if (_disposed) return;

    // Keep the newest entries when the pending queue reaches capacity.
    if (_pending.length >= maxPendingEntries) {
      _pending.removeFirst();
      droppedEntries++;
    }

    _pending.addLast(entry);

    if (_pending.length >= batchSize) {
      unawaited(flush());
    }
  }

  Future<void> flush() {
    final activeFlush = _flushFuture;

    if (activeFlush != null) {
      return activeFlush;
    }

    if (_pending.isEmpty) {
      return Future<void>.value();
    }

    final operation = _flushPending();

    _flushFuture = operation;

    return operation.whenComplete(() {
      if (identical(_flushFuture, operation)) {
        _flushFuture = null;
      }

      if (!_disposed && _pending.length >= batchSize) {
        unawaited(flush());
      }
    });
  }

  Future<void> _flushPending() async {
    while (_pending.isNotEmpty) {
      final batch = <LogEntryEntities>[];

      while (batch.length < batchSize && _pending.isNotEmpty) {
        batch.add(_pending.removeFirst());
      }

      try {
        await repository.saveAll(batch);
        lastError = null;
        lastStackTrace = null;
      } catch (error, stackTrace) {
        failedFlushes++;
        lastError = error;
        lastStackTrace = stackTrace;

        _restoreBatch(batch);
        break;
      }
    }
  }

  void _restoreBatch(List<LogEntryEntities> batch) {
    // Restore failed entries ahead of newer entries.
    // Drop newest pending entries if necessary to respect the queue limit.
    while (_pending.length + batch.length > maxPendingEntries) {
      _pending.removeLast();
      droppedEntries++;
    }

    for (final entry in batch.reversed) {
      _pending.addFirst(entry);
    }
  }

  Future<void> dispose() {
    return _disposeFuture ??= _dispose();
  }

  Future<void> _dispose() async {
    _disposed = true;

    _timer.cancel();

    await _subscription.cancel();

    // Retry pending writes a bounded number of times during shutdown.
    for (var attempt = 0; attempt < 3; attempt++) {
      if (_pending.isEmpty) break;

      await flush();

      if (_pending.isNotEmpty) {
        await Future<void>.delayed(Duration(milliseconds: 100 * (attempt + 1)));
      }
    }
  }
}
