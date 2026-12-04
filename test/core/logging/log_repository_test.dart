import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logger/core/database/app_database.dart';
import 'package:logger/core/database/database_connection.dart';
import 'package:logger/core/logging/data/datasources/log_local_data_source.dart';
import 'package:logger/core/logging/data/repositories/log_repository_impl.dart';
import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';
import 'package:logger/core/logging/domain/enums/log_category_enum.dart';
import 'package:logger/core/logging/domain/enums/log_level_enum.dart';
import 'package:logger/core/security/encryption_service.dart';
import 'package:logger/core/security/secure_key_manager.dart';

class TestKeyManager extends SecureKeyManager {
  TestKeyManager(this.key);

  final String key;

  @override
  Future<String> getOrCreateDatabaseKey() async => key;
}

void main() {
  late Directory temporaryDirectory;
  late AppDatabase database;
  late LogRepositoryImpl repository;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'devlog_repository_test_',
    );

    database = AppDatabase(
      connection: AppDatabaseConnection(
        keyManager: TestKeyManager('repository-test-key'),
        encryptionService: const EncryptionService(),
        databaseFile: File('${temporaryDirectory.path}/repository.sqlite'),
      ),
    );

    repository = LogRepositoryImpl(LogLocalDataSource(database));
  });

  tearDown(() async {
    await database.close();

    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  LogEntryEntities createEntry({
    required String id,
    required DateTime timestamp,
    LogLevelEnum level = LogLevelEnum.info,
    LogCategoryEnum category = LogCategoryEnum.developer,
    String? message = 'Test log',
    Map<String, Object?> metadata = const {},
  }) {
    return LogEntryEntities(
      id: id,
      timestamp: timestamp,
      level: level,
      category: category,
      message: message,
      metadata: metadata,
    );
  }

  group('LogRepository integration tests', () {
    test('saves and retrieves a log entry', () async {
      final entry = createEntry(
        id: 'log-001',
        timestamp: DateTime.utc(2026, 12, 3, 10),
        message: 'Repository test',
        metadata: const {'screen': 'home', 'attempt': 1},
      );

      await repository.save(entry);

      final result = await repository.getRecent(limit: 10);

      expect(result, hasLength(1));
      expect(result.single.id, entry.id);
      expect(result.single.message, entry.message);
      expect(result.single.level, entry.level);
      expect(result.single.category, entry.category);
      expect(result.single.metadata, entry.metadata);
    });

    test('preserves nullable fields', () async {
      final entry = createEntry(
        id: 'log-002',
        timestamp: DateTime.utc(2026, 12, 3),
        level: LogLevelEnum.info,
        message: null,
      );

      await repository.save(entry);

      final result = await repository.getRecent(limit: 10);

      expect(result, hasLength(1));

      // Log level is required and must retain its value.
      expect(result.single.level, LogLevelEnum.info);

      // Message is nullable and must remain null.
      expect(result.single.message, isNull);
    });

    test('saves multiple entries and returns newest first', () async {
      final entries = [
        createEntry(
          id: 'log-older',
          timestamp: DateTime.utc(2026, 12, 1),
          message: 'Older log',
        ),
        createEntry(
          id: 'log-newer',
          timestamp: DateTime.utc(2026, 12, 3),
          message: 'Newer log',
        ),
        createEntry(
          id: 'log-middle',
          timestamp: DateTime.utc(2026, 12, 2),
          message: 'Middle log',
        ),
      ];

      await repository.saveAll(entries);

      final result = await repository.getRecent(limit: 10);

      expect(result.map((entry) => entry.id).toList(), [
        'log-newer',
        'log-middle',
        'log-older',
      ]);
    });

    test('supports cursor-based pagination', () async {
      await repository.saveAll([
        createEntry(id: 'log-1', timestamp: DateTime.utc(2026, 12, 3, 12)),
        createEntry(id: 'log-2', timestamp: DateTime.utc(2026, 12, 3, 11)),
        createEntry(id: 'log-3', timestamp: DateTime.utc(2026, 12, 3, 10)),
      ]);

      final firstPage = await repository.getRecent(limit: 2);

      expect(firstPage.map((entry) => entry.id).toList(), ['log-1', 'log-2']);

      final secondPage = await repository.getRecent(
        limit: 2,
        cursor: firstPage.last.id,
      );

      expect(secondPage.map((entry) => entry.id).toList(), ['log-3']);
    });

    test('deletes a log entry', () async {
      await repository.save(
        createEntry(id: 'log-delete', timestamp: DateTime.utc(2026, 12, 3)),
      );

      await repository.delete('log-delete');

      final result = await repository.getRecent(limit: 10);

      expect(result, isEmpty);
    });

    test('clears all log entries', () async {
      await repository.saveAll([
        createEntry(id: 'log-a', timestamp: DateTime.utc(2026, 12, 2)),
        createEntry(id: 'log-b', timestamp: DateTime.utc(2026, 12, 3)),
      ]);

      await repository.clear();

      final result = await repository.getRecent(limit: 10);

      expect(result, isEmpty);
    });

    test('deletes entries older than the retention cutoff', () async {
      final cutoff = DateTime.utc(2026, 11, 4, 12);

      await repository.saveAll([
        createEntry(
          id: 'log-expired',
          timestamp: cutoff.subtract(const Duration(milliseconds: 1)),
        ),
        createEntry(id: 'log-cutoff', timestamp: cutoff),
        createEntry(
          id: 'log-recent',
          timestamp: cutoff.add(const Duration(days: 1)),
        ),
      ]);

      final deletedCount = await repository.deleteOlderThan(cutoff);

      expect(deletedCount, 1);

      final remaining = await repository.getRecent(limit: 10);

      expect(remaining.map((entry) => entry.id).toSet(), {
        'log-cutoff',
        'log-recent',
      });
    });

    test('returns zero when no entries are older than the cutoff', () async {
      final cutoff = DateTime.utc(2026, 11, 4, 12);

      await repository.saveAll([
        createEntry(id: 'log-cutoff', timestamp: cutoff),
        createEntry(
          id: 'log-newer',
          timestamp: cutoff.add(const Duration(hours: 1)),
        ),
      ]);

      final deletedCount = await repository.deleteOlderThan(cutoff);

      expect(deletedCount, 0);

      final remaining = await repository.getRecent(limit: 10);

      expect(remaining, hasLength(2));
    });

    test('returns empty list for invalid limit', () async {
      final result = await repository.getRecent(limit: 0);

      expect(result, isEmpty);
    });

    test('updating an existing ID replaces its values', () async {
      await repository.save(
        createEntry(
          id: 'log-update',
          timestamp: DateTime.utc(2026, 12, 1),
          message: 'Original message',
        ),
      );

      await repository.save(
        createEntry(
          id: 'log-update',
          timestamp: DateTime.utc(2026, 12, 2),
          message: 'Updated message',
          level: LogLevelEnum.warning,
        ),
      );

      final result = await repository.getRecent(limit: 10);

      expect(result, hasLength(1));
      expect(result.single.message, 'Updated message');
      expect(result.single.level, LogLevelEnum.warning);
    });

    test(
      'paginates correctly when multiple entries have identical timestamps',
      () async {
        final timestamp = DateTime.utc(2026, 12, 3, 12);

        await repository.saveAll([
          createEntry(id: 'log-a', timestamp: timestamp),
          createEntry(id: 'log-b', timestamp: timestamp),
          createEntry(id: 'log-c', timestamp: timestamp),
          createEntry(id: 'log-d', timestamp: timestamp),
        ]);

        final firstPage = await repository.getRecent(limit: 2);

        expect(firstPage.map((entry) => entry.id).toList(), ['log-d', 'log-c']);

        final secondPage = await repository.getRecent(
          limit: 2,
          cursor: firstPage.last.id,
        );

        expect(secondPage.map((entry) => entry.id).toList(), [
          'log-b',
          'log-a',
        ]);

        final allIds = [
          ...firstPage.map((entry) => entry.id),
          ...secondPage.map((entry) => entry.id),
        ];

        expect(allIds.toSet(), hasLength(4));
        expect(allIds, hasLength(4));
      },
    );

    test('returns empty list for an unknown cursor', () async {
      await repository.saveAll([
        createEntry(
          id: 'log-existing-1',
          timestamp: DateTime.utc(2026, 12, 3, 12),
        ),
        createEntry(
          id: 'log-existing-2',
          timestamp: DateTime.utc(2026, 12, 3, 11),
        ),
      ]);

      final result = await repository.getRecent(
        limit: 10,
        cursor: 'log-does-not-exist',
      );

      expect(result, isEmpty);
    });

    test('returns empty list when the cursor entry has been deleted', () async {
      await repository.saveAll([
        createEntry(id: 'log-anchor', timestamp: DateTime.utc(2026, 12, 3, 12)),
        createEntry(id: 'log-older', timestamp: DateTime.utc(2026, 12, 3, 11)),
      ]);

      await repository.delete('log-anchor');

      final result = await repository.getRecent(
        limit: 10,
        cursor: 'log-anchor',
      );

      expect(result, isEmpty);
    });

    test('returns empty list for a negative limit', () async {
      await repository.save(
        createEntry(
          id: 'log-negative-limit',
          timestamp: DateTime.utc(2026, 12, 3),
        ),
      );

      final result = await repository.getRecent(limit: -1);

      expect(result, isEmpty);
    });
  });
}
