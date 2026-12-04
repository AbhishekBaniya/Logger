import 'package:logger/core/applications/repositories/log_retention_settings_repository.dart';
import 'package:logger/core/logging/domain/repositories/log_repository.dart';

class LogRetentionService {
  LogRetentionService({
    required this.repository,
    this.settingsRepository,
    this.retentionPeriod = const Duration(days: 30),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    if (retentionPeriod <= Duration.zero) {
      throw ArgumentError.value(
        retentionPeriod,
        'retentionPeriod',
        'Must be greater than zero.',
      );
    }
  }

  final LogRepository repository;
  final LogRetentionSettingsRepository? settingsRepository;
  final Duration retentionPeriod;
  final DateTime Function() _clock;

  Future<int>? _cleanupFuture;

  Future<int> cleanup() {
    return _cleanupFuture ??= _performCleanup().whenComplete(() {
      _cleanupFuture = null;
    });
  }

  Future<int> _performCleanup() async {
    var effectiveRetentionPeriod = retentionPeriod;

    if (settingsRepository != null) {
      final settings = await settingsRepository!.getSettings();

      if (!settings.enabled) {
        return 0;
      }

      effectiveRetentionPeriod = settings.retentionPeriod;
    }

    final cutoff = _clock().toUtc().subtract(effectiveRetentionPeriod);

    return repository.deleteOlderThan(cutoff);
  }
}
