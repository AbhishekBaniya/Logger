import 'package:flutter_test/flutter_test.dart';
import 'package:logger/core/applications/models/log_retention_settings_model.dart';
import 'package:logger/core/applications/repositories/log_retention_settings_repository.dart';
import 'package:logger/core/applications/services/log_retention_service.dart';
import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';
import 'package:logger/core/logging/domain/enums/log_category_enum.dart';
import 'package:logger/core/logging/domain/enums/log_level_enum.dart';
import 'package:logger/core/logging/domain/repositories/log_repository.dart';

class FakeRetentionRepository implements LogRepository {
  FakeRetentionRepository(this.entries);

  final List<LogEntryEntities> entries;

  DateTime? receivedCutoff;
  int deleteCalls = 0;

  @override
  Future<int> deleteOlderThan(DateTime cutoff) async {
    deleteCalls++;
    receivedCutoff = cutoff;

    final previousLength = entries.length;
    entries.removeWhere((entry) => entry.timestamp.isBefore(cutoff));

    return previousLength - entries.length;
  }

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
  Future<void> clear() async {}
}

LogEntryEntities createEntry(String id, DateTime timestamp) {
  return LogEntryEntities(
    id: id,
    timestamp: timestamp,
    level: LogLevelEnum.info,
    category: LogCategoryEnum.developer,
    message: id,
  );
}

void main() {
  group('LogRetentionService', () {
    final now = DateTime.utc(2026, 12, 4, 12);

    test('deletes entries older than the default 30-day period', () async {
      final entries = [
        createEntry('expired', now.subtract(const Duration(days: 31))),
        createEntry('recent', now.subtract(const Duration(days: 2))),
      ];

      final repository = FakeRetentionRepository(entries);

      final service = LogRetentionService(
        repository: repository,
        clock: () => now,
      );

      final deleted = await service.cleanup();

      expect(deleted, 1);
      expect(entries.map((entry) => entry.id), ['recent']);
      expect(repository.receivedCutoff, now.subtract(const Duration(days: 30)));
    });

    test('retains an entry exactly at the cutoff', () async {
      final cutoff = now.subtract(const Duration(days: 30));

      final entries = [
        createEntry('boundary', cutoff),
        createEntry(
          'expired',
          cutoff.subtract(const Duration(milliseconds: 1)),
        ),
      ];

      final service = LogRetentionService(
        repository: FakeRetentionRepository(entries),
        clock: () => now,
      );

      final deleted = await service.cleanup();

      expect(deleted, 1);
      expect(entries.single.id, 'boundary');
    });

    test('supports a custom retention period', () async {
      final entries = [
        createEntry('expired', now.subtract(const Duration(days: 8))),
        createEntry('recent', now.subtract(const Duration(days: 2))),
      ];

      final repository = FakeRetentionRepository(entries);

      final service = LogRetentionService(
        repository: repository,
        retentionPeriod: const Duration(days: 7),
        clock: () => now,
      );

      expect(await service.cleanup(), 1);
      expect(entries.single.id, 'recent');
    });

    test('returns zero when there are no expired entries', () async {
      final repository = FakeRetentionRepository([
        createEntry('recent', now.subtract(const Duration(days: 1))),
      ]);

      final service = LogRetentionService(
        repository: repository,
        clock: () => now,
      );

      expect(await service.cleanup(), 0);
      expect(repository.deleteCalls, 1);
    });

    test('rejects a zero retention period', () {
      expect(
        () => LogRetentionService(
          repository: FakeRetentionRepository([]),
          retentionPeriod: Duration.zero,
        ),
        throwsArgumentError,
      );
    });

    test('shares an active cleanup operation', () async {
      final entries = [
        createEntry('expired', now.subtract(const Duration(days: 31))),
      ];

      final repository = FakeRetentionRepository(entries);

      final service = LogRetentionService(
        repository: repository,
        clock: () => now,
      );

      final first = service.cleanup();
      final second = service.cleanup();

      expect(identical(first, second), isTrue);

      expect(await first, 1);
      expect(await second, 1);
      expect(repository.deleteCalls, 1);
    });

    test(
      'uses persisted retention settings instead of constructor default',
      () async {
        final entries = [
          createEntry('expired', now.subtract(const Duration(days: 8))),
          createEntry('recent', now.subtract(const Duration(days: 2))),
        ];

        final repository = FakeRetentionRepository(entries);
        final settingsRepository = FakeRetentionSettingsRepository(
          LogRetentionSettingsModel(retentionDays: 7),
        );

        final service = LogRetentionService(
          repository: repository,
          settingsRepository: settingsRepository,
          clock: () => now,
        );

        expect(await service.cleanup(), 1);
        expect(entries.single.id, 'recent');
        expect(
          repository.receivedCutoff,
          now.subtract(const Duration(days: 7)),
        );
        expect(settingsRepository.getCalls, 1);
      },
    );

    test('does not delete logs when retention is disabled', () async {
      final entries = [
        createEntry('old', now.subtract(const Duration(days: 90))),
      ];

      final repository = FakeRetentionRepository(entries);
      final settingsRepository = FakeRetentionSettingsRepository(
        LogRetentionSettingsModel(enabled: false),
      );

      final service = LogRetentionService(
        repository: repository,
        settingsRepository: settingsRepository,
        clock: () => now,
      );

      expect(await service.cleanup(), 0);
      expect(entries, hasLength(1));
      expect(repository.deleteCalls, 0);
    });

    test('uses updated settings on the next cleanup', () async {
      final entries = [
        createEntry('expired', now.subtract(const Duration(days: 15))),
        createEntry('recent', now.subtract(const Duration(days: 2))),
      ];

      final repository = FakeRetentionRepository(entries);
      final settingsRepository = FakeRetentionSettingsRepository(
        LogRetentionSettingsModel(retentionDays: 30),
      );

      final service = LogRetentionService(
        repository: repository,
        settingsRepository: settingsRepository,
        clock: () => now,
      );

      expect(await service.cleanup(), 0);
      expect(entries, hasLength(2));

      await settingsRepository.saveSettings(
        LogRetentionSettingsModel(retentionDays: 7),
      );

      expect(await service.cleanup(), 1);
      expect(entries.single.id, 'recent');
      expect(settingsRepository.getCalls, 2);
      expect(settingsRepository.saveCalls, 1);
    });

    test('uses default 30-day settings when settings repository returns '
        'default settings', () async {
      final repository = FakeRetentionRepository([
        createEntry('expired', now.subtract(const Duration(days: 31))),
        createEntry('recent', now.subtract(const Duration(days: 2))),
      ]);

      final settingsRepository = FakeRetentionSettingsRepository(
        LogRetentionSettingsModel(),
      );

      final service = LogRetentionService(
        repository: repository,
        settingsRepository: settingsRepository,
        clock: () => now,
      );

      expect(await service.cleanup(), 1);
      expect(repository.receivedCutoff, now.subtract(const Duration(days: 30)));
    });
  });
}

class FakeRetentionSettingsRepository
    implements LogRetentionSettingsRepository {
  FakeRetentionSettingsRepository(this.settings);

  LogRetentionSettingsModel settings;
  int getCalls = 0;
  int saveCalls = 0;

  @override
  Future<LogRetentionSettingsModel> getSettings() async {
    getCalls++;
    return settings;
  }

  @override
  Future<void> saveSettings(LogRetentionSettingsModel settings) async {
    saveCalls++;
    this.settings = settings;
  }
}
