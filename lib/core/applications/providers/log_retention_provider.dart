import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/core/applications/providers/log_retention_settings_provider.dart';
import 'package:logger/core/applications/services/log_retention_service.dart';
import 'package:logger/core/logging/presentation/providers/log_repository_providers.dart';

final logRetentionServiceProvider = Provider<LogRetentionService>((ref) {
  return LogRetentionService(
    repository: ref.watch(logRepositoryProvider),
    settingsRepository: ref.watch(logRetentionSettingsRepositoryProvider),
  );
});
