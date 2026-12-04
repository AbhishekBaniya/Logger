import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/core/applications/services/app_logger_service.dart';
import 'package:logger/core/applications/services/log_retention_bootstrap_service.dart';
import 'package:logger/core/applications/services/log_retention_service.dart';
import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';
import 'package:logger/core/logging/domain/repositories/log_repository.dart';

class FakeLogRepository implements LogRepository {
  int deleteOlderThanCalls = 0;
  int deletedCount = 0;
  DateTime? lastCutoff;
  Completer<void>? deleteGate;

  @override
  Future<void> save(LogEntryEntities entry) async {}

  @override
  Future<void> saveAll(List<LogEntryEntities> entries) async {}

  @override
  Future<List<LogEntryEntities>> getRecent({
    required int limit,
    String? cursor,
  }) async => [];

  @override
  Future<void> delete(String id) async {}

  @override
  Future<int> deleteOlderThan(DateTime cutoff) async {
    deleteOlderThanCalls++;
    lastCutoff = cutoff;

    final gate = deleteGate;
    if (gate != null) {
      await gate.future;
    }

    return deletedCount;
  }

  @override
  Future<void> clear() async {}
}

void main() {
  group('LogRetentionBootstrapService', () {
    late FakeLogRepository repository;
    late AppLoggerService logger;
    late LogRetentionBootstrapService bootstrapService;

    setUp(() {
      repository = FakeLogRepository();
      logger = AppLoggerService();

      bootstrapService = LogRetentionBootstrapService(
        retentionService: LogRetentionService(repository: repository),
        logger: logger,
        interval: const Duration(hours: 24),
      );
    });

    tearDown(() async {
      bootstrapService.dispose();
      await logger.dispose();
    });

    test('runs cleanup immediately when started', () {
      fakeAsync((async) {
        bootstrapService.start();

        async.flushMicrotasks();

        expect(repository.deleteOlderThanCalls, 1);
        expect(repository.lastCutoff, isNotNull);
      });
    });

    test('does not start duplicate cleanup timers', () {
      fakeAsync((async) {
        bootstrapService.start();
        bootstrapService.start();

        async.flushMicrotasks();

        expect(repository.deleteOlderThanCalls, 1);
      });
    });

    test('runs cleanup after the configured interval', () {
      fakeAsync((async) {
        bootstrapService.start();
        async.flushMicrotasks();

        expect(repository.deleteOlderThanCalls, 1);

        async.elapse(const Duration(hours: 24));
        async.flushMicrotasks();

        expect(repository.deleteOlderThanCalls, 2);
      });
    });

    test('does not run cleanup after disposal', () {
      fakeAsync((async) {
        bootstrapService.start();
        async.flushMicrotasks();

        expect(repository.deleteOlderThanCalls, 1);

        bootstrapService.dispose();

        async.elapse(const Duration(hours: 48));
        async.flushMicrotasks();

        expect(repository.deleteOlderThanCalls, 1);
      });
    });

    test('logs when expired entries are deleted', () async {
      repository.deletedCount = 5;

      bootstrapService.start();

      await Future<void>.delayed(Duration.zero);

      expect(
        logger.entries.any(
          (entry) =>
              entry.message?.contains('Removed 5 expired log entries') ?? false,
        ),
        isTrue,
      );
    });
    test('does not start scheduler when disposed before start', () async {
      bootstrapService.dispose();

      bootstrapService.start();

      await Future<void>.delayed(Duration.zero);

      expect(repository.deleteOlderThanCalls, 0);
      expect(
        logger.entries.any(
          (entry) =>
              entry.message?.contains('Log retention scheduler started') ??
              false,
        ),
        isFalse,
      );
    });

    test('repeated disposal is safe', () async {
      bootstrapService.start();

      bootstrapService.dispose();
      bootstrapService.dispose();

      await Future<void>.delayed(Duration.zero);

      expect(repository.deleteOlderThanCalls, 1);
    });

    test('does not log cleanup results after disposal', () async {
      bootstrapService.start();

      bootstrapService.dispose();

      await Future<void>.delayed(Duration.zero);

      expect(
        logger.entries.any(
          (entry) =>
              entry.message?.contains('Removed 5 expired log entries') ?? false,
        ),
        isFalse,
      );
    });

    test('runs cleanup when application resumes', () async {
      bootstrapService.start();

      await Future<void>.delayed(Duration.zero);

      expect(repository.deleteOlderThanCalls, 1);

      bootstrapService.onAppResumed();

      await Future<void>.delayed(Duration.zero);

      expect(repository.deleteOlderThanCalls, 2);
    });

    test('ignores resume before scheduler starts', () async {
      bootstrapService.onAppResumed();

      await Future<void>.delayed(Duration.zero);

      expect(repository.deleteOlderThanCalls, 0);
    });

    test('ignores resume after disposal', () async {
      bootstrapService.start();

      await Future<void>.delayed(Duration.zero);

      expect(repository.deleteOlderThanCalls, 1);

      bootstrapService.dispose();
      bootstrapService.onAppResumed();

      await Future<void>.delayed(Duration.zero);

      expect(repository.deleteOlderThanCalls, 1);
    });

    test('does not duplicate concurrent cleanup on repeated resumes', () async {
      final gate = Completer<void>();
      repository.deleteGate = gate;

      bootstrapService.start();

      // Allow the initial cleanup to reach the repository.
      await Future<void>.delayed(Duration.zero);

      expect(repository.deleteOlderThanCalls, 1);

      bootstrapService.onAppResumed();
      bootstrapService.onAppResumed();
      bootstrapService.onAppResumed();

      await Future<void>.delayed(Duration.zero);

      // All resume requests share the active cleanup operation.
      expect(repository.deleteOlderThanCalls, 1);

      gate.complete();

      await Future<void>.delayed(Duration.zero);

      expect(repository.deleteOlderThanCalls, 1);
    });
  });
}
