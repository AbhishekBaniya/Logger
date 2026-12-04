import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/core/applications/data/datasources/log_retention_settings_local_data_source.dart';
import 'package:logger/core/applications/models/log_retention_settings_model.dart';
import 'package:logger/core/database/app_database.dart';
import 'package:logger/core/database/database_connection.dart';
import 'package:logger/core/security/encryption_service.dart';
import 'package:logger/core/security/secure_key_manager.dart';

class TestKeyManager extends SecureKeyManager {
  TestKeyManager(this.testKey);

  final String testKey;

  @override
  Future<String> getOrCreateDatabaseKey() async {
    return testKey;
  }
}

void main() {
  late Directory temporaryDirectory;
  late File databaseFile;
  late EncryptionService encryptionService;

  const correctKey = 'devlog-integration-test-key';
  const incorrectKey = 'incorrect-database-key';

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'devlog_database_test_',
    );

    databaseFile = File('${temporaryDirectory.path}/test_database.sqlite');

    encryptionService = const EncryptionService();
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  AppDatabase createDatabase(String key) {
    return AppDatabase(
      connection: AppDatabaseConnection(
        keyManager: TestKeyManager(key),
        encryptionService: encryptionService,
        databaseFile: databaseFile,
      ),
    );
  }

  group('AppDatabase integration tests', () {
    test('creates database and initializes all tables', () async {
      final database = createDatabase(correctKey);

      try {
        await database.select(database.logEntries).get();

        expect(await databaseFile.exists(), isTrue);
        expect(await database.select(database.projects).get(), isEmpty);
        expect(await database.select(database.devices).get(), isEmpty);
        expect(await database.select(database.syncQueue).get(), isEmpty);
      } finally {
        await database.close();
      }
    });

    test('inserts and retrieves a log entry', () async {
      final database = createDatabase(correctKey);

      try {
        final timestamp = DateTime.now().toUtc().millisecondsSinceEpoch;

        await database
            .into(database.logEntries)
            .insert(
              LogEntriesCompanion.insert(
                id: 'test-log-001',
                timestampUtcMs: timestamp,
                level: const Value(2),
                category: 'developer',
                message: const Value('Integration test log'),
              ),
            );

        final logs = await database.select(database.logEntries).get();

        expect(logs, hasLength(1));
        expect(logs.first.id, 'test-log-001');
        expect(logs.first.message, 'Integration test log');
        expect(logs.first.category, 'developer');
        expect(logs.first.timestampUtcMs, timestamp);
      } finally {
        await database.close();
      }
    });

    test('persists log entries after closing and reopening', () async {
      final firstDatabase = createDatabase(correctKey);

      try {
        await firstDatabase
            .into(firstDatabase.logEntries)
            .insert(
              LogEntriesCompanion.insert(
                id: 'persistent-log-001',
                timestampUtcMs: 1796300000000,
                level: const Value(3),
                category: 'system',
                message: const Value('This log must survive reopening'),
              ),
            );
      } finally {
        await firstDatabase.close();
      }

      final reopenedDatabase = createDatabase(correctKey);

      try {
        final logs = await reopenedDatabase
            .select(reopenedDatabase.logEntries)
            .get();

        expect(logs, hasLength(1));
        expect(logs.single.id, 'persistent-log-001');
        expect(logs.single.message, 'This log must survive reopening');
      } finally {
        await reopenedDatabase.close();
      }
    });

    test('rejects an incorrect encryption key', () async {
      final originalDatabase = createDatabase(correctKey);

      try {
        await originalDatabase
            .into(originalDatabase.logEntries)
            .insert(
              LogEntriesCompanion.insert(
                id: 'encrypted-log-001',
                timestampUtcMs: 1796300000000,
                level: const Value(4),
                category: 'security',
                message: const Value('Encrypted database verification'),
              ),
            );
      } finally {
        await originalDatabase.close();
      }

      final wrongKeyDatabase = createDatabase(incorrectKey);

      try {
        await expectLater(
          wrongKeyDatabase.select(wrongKeyDatabase.logEntries).get(),
          throwsA(anything),
        );
      } finally {
        await wrongKeyDatabase.close();
      }
    });

    test('database file does not expose plaintext SQLite header', () async {
      final database = createDatabase(correctKey);

      try {
        await database.select(database.logEntries).get();
      } finally {
        await database.close();
      }

      final bytes = await databaseFile
          .openRead(0, 16)
          .fold<List<int>>([], (previous, chunk) => previous..addAll(chunk));

      expect(bytes.length, 16);

      const sqliteHeader = 'SQLite format 3\u0000';
      final actualHeader = String.fromCharCodes(bytes);

      expect(actualHeader, isNot(sqliteHeader));
    });

    test(
      'creates the composite pagination index on a fresh database',
      () async {
        final database = createDatabase(correctKey);

        try {
          final indexes = await database.customSelect('''
          SELECT name
          FROM sqlite_master
          WHERE type = 'index'
          AND name = 'idx_log_entries_timestamp_id'
        ''').get();

          expect(indexes, hasLength(1));
          expect(
            indexes.single.read<String>('name'),
            'idx_log_entries_timestamp_id',
          );
        } finally {
          await database.close();
        }
      },
    );

    test('upgrades version 1 database and preserves existing logs', () async {
      final versionOneDatabase = createDatabase(correctKey);

      try {
        await versionOneDatabase
            .into(versionOneDatabase.logEntries)
            .insert(
              LogEntriesCompanion.insert(
                id: 'migration-log-001',
                timestampUtcMs: 1796300000000,
                level: const Value(2),
                category: 'system',
                message: const Value('Existing log before migration'),
              ),
            );

        // Simulate the schema of the previous version.
        await versionOneDatabase.customStatement('''
          DROP INDEX IF EXISTS idx_log_entries_timestamp_id;
        ''');

        await versionOneDatabase.customStatement('PRAGMA user_version = 1;');
      } finally {
        await versionOneDatabase.close();
      }

      final upgradedDatabase = createDatabase(correctKey);

      try {
        final logs = await upgradedDatabase
            .select(upgradedDatabase.logEntries)
            .get();

        expect(logs, hasLength(1));
        expect(logs.single.id, 'migration-log-001');
        expect(logs.single.message, 'Existing log before migration');

        final indexes = await upgradedDatabase.customSelect('''
          SELECT name
          FROM sqlite_master
          WHERE type = 'index'
          AND name = 'idx_log_entries_timestamp_id'
        ''').get();

        expect(indexes, hasLength(1));
      } finally {
        await upgradedDatabase.close();
      }
    });

    test('uses composite index for cursor pagination query', () async {
      final database = createDatabase(correctKey);

      try {
        final plan = await database.customSelect('''
          EXPLAIN QUERY PLAN
          SELECT *
          FROM log_entries
          WHERE
            timestamp_utc_ms < 1796300000000
            OR (
              timestamp_utc_ms = 1796300000000
              AND id < 'migration-log-001'
            )
          ORDER BY timestamp_utc_ms DESC, id DESC
          LIMIT 50;
        ''').get();

        final queryPlan = plan
            .map((row) => row.read<String>('detail'))
            .join('\n');

        expect(
          queryPlan,
          contains('idx_log_entries_timestamp_id'),
          reason:
              'SQLite should use the composite pagination index. '
              'Actual query plan:\n$queryPlan',
        );
      } finally {
        await database.close();
      }
    });

    test('creates and persists default retention settings', () async {
      final database = createDatabase(correctKey);

      try {
        final dataSource = LogRetentionSettingsLocalDataSource(database);

        final settings = await dataSource.getSettings();

        expect(settings.enabled, isTrue);
        expect(settings.retentionDays, 30);

        final records = await database
            .select(database.logRetentionSettings)
            .get();

        expect(records, hasLength(1));
        expect(records.single.id, 1);
        expect(records.single.enabled, isTrue);
        expect(records.single.retentionDays, 30);
      } finally {
        await database.close();
      }
    });

    test('persists updated retention settings after database reopen', () async {
      final firstDatabase = createDatabase(correctKey);

      try {
        final dataSource = LogRetentionSettingsLocalDataSource(firstDatabase);

        await dataSource.saveSettings(
          LogRetentionSettingsModel(enabled: false, retentionDays: 14),
        );
      } finally {
        await firstDatabase.close();
      }

      final reopenedDatabase = createDatabase(correctKey);

      try {
        final dataSource = LogRetentionSettingsLocalDataSource(
          reopenedDatabase,
        );

        final settings = await dataSource.getSettings();

        expect(settings.enabled, isFalse);
        expect(settings.retentionDays, 14);
      } finally {
        await reopenedDatabase.close();
      }
    });

    test(
      'creates retention settings table during version 1 migration',
      () async {
        final versionOneDatabase = createDatabase(correctKey);

        try {
          await versionOneDatabase.customStatement('''
          DROP INDEX IF EXISTS idx_log_entries_timestamp_id;
          DROP TABLE IF EXISTS log_retention_settings;
        ''');

          await versionOneDatabase.customStatement('PRAGMA user_version = 1;');
        } finally {
          await versionOneDatabase.close();
        }

        final upgradedDatabase = createDatabase(correctKey);

        try {
          final tables = await upgradedDatabase.customSelect('''
          SELECT name
          FROM sqlite_master
          WHERE type = 'table'
          AND name = 'log_retention_settings'
        ''').get();

          expect(tables, hasLength(1));

          final dataSource = LogRetentionSettingsLocalDataSource(
            upgradedDatabase,
          );

          final settings = await dataSource.getSettings();

          expect(settings.enabled, isTrue);
          expect(settings.retentionDays, 30);

          final indexes = await upgradedDatabase.customSelect('''
          SELECT name
          FROM sqlite_master
          WHERE type = 'index'
          AND name = 'idx_log_entries_timestamp_id'
        ''').get();

          expect(indexes, hasLength(1));
        } finally {
          await upgradedDatabase.close();
        }
      },
    );
  });
}
