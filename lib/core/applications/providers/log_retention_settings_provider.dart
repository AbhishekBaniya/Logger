import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/core/applications/data/datasources/log_retention_settings_local_data_source.dart';
import 'package:logger/core/applications/data/repositories/log_retention_settings_repository_impl.dart';
import 'package:logger/core/applications/repositories/log_retention_settings_repository.dart';
import 'package:logger/core/database/provider/database_providers.dart';

final logRetentionSettingsLocalDataSourceProvider =
    Provider<LogRetentionSettingsLocalDataSource>((ref) {
      return LogRetentionSettingsLocalDataSource(
        ref.watch(appDatabaseProvider),
      );
    });

final logRetentionSettingsRepositoryProvider =
    Provider<LogRetentionSettingsRepository>((ref) {
      return LogRetentionSettingsRepositoryImpl(
        ref.watch(logRetentionSettingsLocalDataSourceProvider),
      );
    });
