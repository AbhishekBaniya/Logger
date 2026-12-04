import 'package:drift/drift.dart';
import 'package:logger/core/applications/models/log_retention_settings_model.dart';
import 'package:logger/core/database/app_database.dart';

class LogRetentionSettingsLocalDataSource {
  const LogRetentionSettingsLocalDataSource(this._database);

  final AppDatabase _database;

  Future<LogRetentionSettingsModel> getSettings() async {
    final record = await (_database.select(
      _database.logRetentionSettings,
    )..where((table) => table.id.equals(1))).getSingleOrNull();

    if (record == null) {
      final defaults = LogRetentionSettingsModel();
      await saveSettings(defaults);
      return defaults;
    }

    return LogRetentionSettingsModel(
      enabled: record.enabled,
      retentionDays: record.retentionDays,
    );
  }

  Future<void> saveSettings(LogRetentionSettingsModel settings) async {
    await _database
        .into(_database.logRetentionSettings)
        .insertOnConflictUpdate(
          LogRetentionSettingsCompanion(
            id: const Value(1),
            enabled: Value(settings.enabled),
            retentionDays: Value(settings.retentionDays),
          ),
        );
  }
}
