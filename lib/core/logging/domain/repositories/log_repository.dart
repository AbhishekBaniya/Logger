import 'package:logger/core/applications/models/log_retention_settings_model.dart';
import 'package:logger/core/applications/repositories/log_retention_settings_repository.dart';
import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';

abstract interface class LogRepository {
  Future<void> save(LogEntryEntities entry);

  Future<void> saveAll(List<LogEntryEntities> entries);

  Future<List<LogEntryEntities>> getRecent({
    required int limit,
    String? cursor,
  });

  Future<void> delete(String id);

  Future<int> deleteOlderThan(DateTime cutoff);

  Future<void> clear();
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
