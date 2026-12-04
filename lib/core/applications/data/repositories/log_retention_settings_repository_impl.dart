import 'package:logger/core/applications/data/datasources/log_retention_settings_local_data_source.dart';
import 'package:logger/core/applications/models/log_retention_settings_model.dart';
import 'package:logger/core/applications/repositories/log_retention_settings_repository.dart';

class LogRetentionSettingsRepositoryImpl
    implements LogRetentionSettingsRepository {
  const LogRetentionSettingsRepositoryImpl(this._localDataSource);

  final LogRetentionSettingsLocalDataSource _localDataSource;

  @override
  Future<LogRetentionSettingsModel> getSettings() {
    return _localDataSource.getSettings();
  }

  @override
  Future<void> saveSettings(LogRetentionSettingsModel settings) {
    return _localDataSource.saveSettings(settings);
  }
}
