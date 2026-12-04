import 'package:flutter/foundation.dart';
import 'package:logger/core/applications/services/app_logger_service.dart';

abstract final class ErrorHandler {
  static void install(AppLoggerService logger) {
    FlutterError.onError = (details) {
      logger.fatal(
        'Flutter framework exception',
        tag: 'FlutterError',
        source: details.library,
        error: details.exception,
        stackTrace: details.stack,
        metadata: {'context': details.context?.toDescription()},
      );

      FlutterError.presentError(details);
    };

    PlatformDispatcher.instance.onError = (error, stackTrace) {
      logger.fatal(
        'Uncaught platform exception',
        tag: 'PlatformDispatcher',
        error: error,
        stackTrace: stackTrace,
      );

      return true;
    };
  }
}
