/*import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/core/applications/services/app_logger_service.dart';
import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';

final appLoggerProvider = Provider<AppLoggerService>(
  (ref) => throw StateError('AppLogger must be initialized during bootstrap.'),
);

final liveLogsProvider = StreamProvider<LogEntryEntities>((ref) {
  return ref.watch(appLoggerProvider).stream;
});

final logHistoryProvider = Provider<List<LogEntryEntities>>((ref) {
  return ref.watch(appLoggerProvider).entries;
});*/

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/core/applications/services/app_logger_service.dart';
import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';

final appLoggerProvider = Provider<AppLoggerService>(
  (ref) => throw StateError('AppLogger must be initialized during bootstrap.'),
);

class LogHistoryNotifier extends Notifier<List<LogEntryEntities>> {
  StreamSubscription<LogEntryEntities>? _subscription;

  @override
  List<LogEntryEntities> build() {
    final logger = ref.watch(appLoggerProvider);

    ref.onDispose(() {
      _subscription?.cancel();
    });

    _subscription = logger.stream.listen((entry) {
      state = List.unmodifiable([...state, entry]);
    });

    return logger.entries;
  }

  void clear() {
    ref.read(appLoggerProvider).clearMemory();
    state = const [];
  }
}

final logHistoryProvider =
    NotifierProvider<LogHistoryNotifier, List<LogEntryEntities>>(
      LogHistoryNotifier.new,
    );
