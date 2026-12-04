import 'package:logger/core/applications/models/log_retention_settings_model.dart';

abstract interface class LogRetentionSettingsRepository {
  Future<LogRetentionSettingsModel> getSettings();

  Future<void> saveSettings(LogRetentionSettingsModel settings);
}
