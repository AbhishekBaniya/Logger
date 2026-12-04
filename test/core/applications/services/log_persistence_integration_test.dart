import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logger/core/applications/services/app_logger_service.dart';
import 'package:logger/core/applications/services/log_persistence_service.dart';
import 'package:logger/core/database/app_database.dart';
import 'package:logger/core/database/database_connection.dart';
import 'package:logger/core/logging/data/datasources/log_local_data_source.dart';
import 'package:logger/core/logging/data/repositories/log_repository_impl.dart';
import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';
import 'package:logger/core/logging/domain/enums/log_level_enum.dart';
import 'package:logger/core/logging/domain/repositories/log_repository.dart';
import 'package:logger/core/security/encryption_service.dart';
import 'package:logger/core/security/secure_key_manager.dart';

class IntegrationTestKeyManager extends SecureKeyManager {
  IntegrationTestKeyManager(this.key);

  final String key;

  @override
  Future<String> getOrCreateDatabaseKey() async => key;
}

void main() {
  group('Log persistence integration', () {
    late Directory temporaryDirectory;
    late AppDatabase database;
    late AppLoggerService logger;
    late LogRepository repository;
    late LogPersistenceService persistenceService;

    setUp(() async {
      temporaryDirectory = await Directory.systemTemp.createTemp(
        'devlog_persistence_integration_',
      );

      database = AppDatabase(
        connection: AppDatabaseConnection(
          keyManager: IntegrationTestKeyManager(
            'integration-test-encryption-key',
          ),
          encryptionService: const EncryptionService(),
          databaseFile: File('${temporaryDirectory.path}/integration.sqlite'),
        ),
      );

      repository = LogRepositoryImpl(LogLocalDataSource(database));
      logger = AppLoggerService();

      // Subscribe before producing log events.
      persistenceService = LogPersistenceService(
        loggerStream: logger.stream,
        repository: repository,
        batchSize: 2,
        maxPendingEntries: 100,
        flushInterval: const Duration(hours: 1),
      );
    });

    tearDown(() async {
      await persistenceService.dispose();
      await logger.dispose();
      await database.close();

      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    });

    test('persists actual application logs into encrypted database', () async {
      final firstEntry = logger.log(
        message: 'Application started',
        level: LogLevelEnum.info,
        tag: 'Bootstrap',
        metadata: const {'environment': 'integration-test', 'version': '1.0.0'},
      );

      final secondEntry = logger.error(
        'API request failed',
        tag: 'Network',
        error: Exception('Connection timeout'),
        stackTrace: StackTrace.current,
      );

      // Allow the broadcast stream to deliver both entries.
      await Future<void>.delayed(Duration.zero);

      await persistenceService.flush();

      final storedEntries = await repository.getRecent(limit: 10);

      expect(storedEntries, hasLength(2));

      final storedById = {for (final entry in storedEntries) entry.id: entry};

      expect(storedById, contains(firstEntry.id));
      expect(storedById, contains(secondEntry.id));

      final storedFirst = storedById[firstEntry.id]!;

      expect(storedFirst.message, 'Application started');
      expect(storedFirst.tag, 'Bootstrap');
      expect(storedFirst.metadata['environment'], 'integration-test');
      expect(storedFirst.metadata['version'], '1.0.0');

      final storedSecond = storedById[secondEntry.id]!;

      expect(storedSecond.message, 'API request failed');
      expect(storedSecond.tag, 'Network');
      expect(storedSecond.error, contains('Connection timeout'));
      expect(storedSecond.stackTrace, isNotNull);
    });

    test('persists a single entry below the batch threshold', () async {
      final entry = logger.info('Single pending log', tag: 'ManualFlush');

      // Allow the broadcast stream to deliver the entry.
      await Future<void>.delayed(Duration.zero);

      expect(persistenceService.pendingEntries, 1);

      await persistenceService.flush();

      expect(persistenceService.pendingEntries, 0);

      final storedEntries = await repository.getRecent(limit: 10);

      expect(storedEntries, hasLength(1));
      expect(storedEntries.single.id, entry.id);
      expect(storedEntries.single.message, 'Single pending log');
    });

    test('restores persisted logs after database close and reopen', () async {
      final entry = logger.log(
        message: 'Survives application restart',
        level: LogLevelEnum.info,
        tag: 'Recovery',
        metadata: const {'recovery_test': true, 'version': '1.0.0'},
      );

      // Wait for the broadcast stream to deliver the entry.
      await Future<void>.delayed(Duration.zero);

      // Persist all pending entries and stop the persistence service.
      await persistenceService.flush();
      await persistenceService.dispose();

      // Close the original database connection.
      await database.close();

      // Reopen the same database file with the same encryption key.
      database = AppDatabase(
        connection: AppDatabaseConnection(
          keyManager: IntegrationTestKeyManager(
            'integration-test-encryption-key',
          ),
          encryptionService: const EncryptionService(),
          databaseFile: File('${temporaryDirectory.path}/integration.sqlite'),
        ),
      );

      // Create a fresh repository using the reopened database.
      repository = LogRepositoryImpl(LogLocalDataSource(database));

      // Retrieve data from the newly opened connection.
      final restoredEntries = await repository.getRecent(limit: 10);

      expect(restoredEntries, hasLength(1));

      final restoredEntry = restoredEntries.single;

      expect(restoredEntry.id, entry.id);
      expect(restoredEntry.message, 'Survives application restart');
      expect(restoredEntry.tag, 'Recovery');
      expect(restoredEntry.metadata['recovery_test'], true);
      expect(restoredEntry.metadata['version'], '1.0.0');
    });

    test(
      'does not create duplicate rows when retrying after a committed write',
      () async {
        // Stop the original persistence service.
        await persistenceService.dispose();

        final retryRepository = CommitThenFailLogRepository(repository);

        // Subscribe a new persistence service to the same logger.
        persistenceService = LogPersistenceService(
          loggerStream: logger.stream,
          repository: retryRepository,
          batchSize: 2,
          maxPendingEntries: 100,
          flushInterval: const Duration(hours: 1),
        );

        final entry = logger.log(
          message: 'Retry idempotency verification',
          level: LogLevelEnum.info,
          tag: 'RetryTest',
          metadata: const {'retry_test': true},
        );

        await Future<void>.delayed(Duration.zero);

        // First attempt commits, but reports a simulated failure.
        await persistenceService.flush();

        expect(retryRepository.saveAllCalls, 1);
        expect(persistenceService.pendingEntries, 1);
        expect(persistenceService.failedFlushes, 1);

        // Second attempt writes the same ID again.
        await persistenceService.flush();

        expect(retryRepository.saveAllCalls, 2);
        expect(persistenceService.pendingEntries, 0);

        // Read directly from the actual encrypted database.
        final storedEntries = await repository.getRecent(limit: 10);

        // The same ID must exist only once.
        final matchingEntries = storedEntries
            .where((stored) => stored.id == entry.id)
            .toList();

        expect(matchingEntries, hasLength(1));
        expect(
          matchingEntries.single.message,
          'Retry idempotency verification',
        );
        expect(matchingEntries.single.metadata['retry_test'], true);
      },
    );
  });
}

class CommitThenFailLogRepository implements LogRepository {
  CommitThenFailLogRepository(this.delegate);

  final LogRepository delegate;

  int saveAllCalls = 0;
  bool shouldFailAfterFirstCommit = true;

  @override
  Future<void> saveAll(List<LogEntryEntities> entries) async {
    saveAllCalls++;

    // Simulate a successful database commit.
    await delegate.saveAll(entries);

    // Simulate the caller receiving an error after the commit.
    if (shouldFailAfterFirstCommit) {
      shouldFailAfterFirstCommit = false;
      throw StateError('Simulated failure after database commit');
    }
  }

  @override
  Future<void> save(LogEntryEntities entry) {
    return delegate.save(entry);
  }

  @override
  Future<List<LogEntryEntities>> getRecent({
    required int limit,
    String? cursor,
  }) {
    return delegate.getRecent(limit: limit, cursor: cursor);
  }

  @override
  Future<void> delete(String id) {
    return delegate.delete(id);
  }

  @override
  Future<int> deleteOlderThan(DateTime cutoff) {
    return delegate.deleteOlderThan(cutoff);
  }

  @override
  Future<void> clear() {
    return delegate.clear();
  }
}
