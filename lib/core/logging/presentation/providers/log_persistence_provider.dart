import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/core/applications/services/log_persistence_service.dart';
import 'package:logger/core/logging/presentation/providers/log_repository_providers.dart';
import 'package:logger/core/logging/presentation/providers/logger_providers.dart';

final logPersistenceServiceProvider = Provider<LogPersistenceService>((ref) {
  final logger = ref.watch(appLoggerProvider);
  final repository = ref.watch(logRepositoryProvider);

  final service = LogPersistenceService(
    loggerStream: logger.stream,
    repository: repository,
    batchSize: 100,
    maxPendingEntries: 5000,
    flushInterval: const Duration(seconds: 2),
  );

  ref.onDispose(() {
    unawaited(service.dispose());
  });

  return service;
});
