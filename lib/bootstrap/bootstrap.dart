import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/app/logger_app/logger_app.dart';
import 'package:logger/core/applications/providers/log_retention_provider.dart';
import 'package:logger/core/applications/services/app_logger_service.dart';
import 'package:logger/core/applications/services/log_retention_bootstrap_service.dart';
import 'package:logger/core/logging/presentation/providers/log_persistence_provider.dart';
import 'package:logger/core/logging/presentation/providers/logger_providers.dart';

import 'error_handler.dart';

void bootstrap() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    ProviderScope(
      overrides: [
        appLoggerProvider.overrideWith((ref) {
          final logger = AppLoggerService();
          ErrorHandler.install(logger);

          ref.onDispose(() {
            unawaited(logger.dispose());
          });

          return logger;
        }),
      ],
      child: const _LoggerBootstrap(),
    ),
  );
}

class _LoggerBootstrap extends ConsumerStatefulWidget {
  const _LoggerBootstrap();

  @override
  ConsumerState<_LoggerBootstrap> createState() => _LoggerBootstrapState();
}

class _LoggerBootstrapState extends ConsumerState<_LoggerBootstrap>
    with WidgetsBindingObserver {
  LogRetentionBootstrapService? _retentionBootstrapService;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    // Start persistence before generating application logs.
    ref.read(logPersistenceServiceProvider);

    final logger = ref.read(appLoggerProvider);
    final retentionService = ref.read(logRetentionServiceProvider);

    _retentionBootstrapService = LogRetentionBootstrapService(
      retentionService: retentionService,
      logger: logger,
      interval: const Duration(hours: 24),
    );

    _retentionBootstrapService!.start();

    logger.info('Application bootstrap completed', tag: 'Bootstrap');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _retentionBootstrapService?.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _retentionBootstrapService?.dispose();
    _retentionBootstrapService = null;

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const LoggerApp();
  }
}
