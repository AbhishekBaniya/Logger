import 'package:flutter_test/flutter_test.dart';
import 'package:logger/core/applications/services/app_logger_service.dart';
import 'package:logger/core/logging/domain/enums/log_category_enum.dart';
import 'package:logger/core/logging/domain/enums/log_level_enum.dart';

void main() {
  group('AppLogger', () {
    late AppLoggerService logger;

    setUp(() {
      logger = AppLoggerService(maxEntries: 3);
    });

    tearDown(() async {
      await logger.dispose();
    });

    test('creates a valid log entry', () {
      final entry = logger.info('Application started', tag: 'Bootstrap');

      expect(entry.message, 'Application started');
      expect(entry.level, LogLevelEnum.info);
      expect(entry.tag, 'Bootstrap');
      expect(entry.id, isNotEmpty);
      expect(entry.timestamp.isUtc, isTrue);
    });

    test('generates unique identifiers', () {
      final first = logger.info('First');
      final second = logger.info('Second');

      expect(first.id, isNot(second.id));
    });

    test('supports all severity levels', () {
      for (final level in LogLevelEnum.values) {
        logger.log(message: 'Testing ${level.label}', level: level);
      }

      // Buffer is deliberately limited to 3.
      expect(logger.entries, hasLength(3));
      expect(logger.entries.last.level, LogLevelEnum.fatal);
    });

    test('supports different categories', () {
      final entry = logger.log(
        message: 'Device health changed',
        category: LogCategoryEnum.system,
      );

      expect(entry.category, LogCategoryEnum.system);
    });

    test('removes oldest records when buffer is full', () {
      logger.info('First');
      logger.info('Second');
      logger.info('Third');
      logger.info('Fourth');

      expect(logger.entries.length, 3);
      expect(logger.entries.first.message, 'Second');
      expect(logger.entries.last.message, 'Fourth');
    });

    test('captures exception and stack trace', () {
      final entry = logger.error(
        'Request failed',
        error: Exception('Network failure'),
        stackTrace: StackTrace.current,
      );

      expect(entry.error, contains('Network failure'));
      expect(entry.stackTrace, isNotNull);
    });

    test('publishes individual log events', () async {
      final eventFuture = logger.stream.first;

      logger.info('Live event');

      final event = await eventFuture;

      expect(event.message, 'Live event');
    });

    test('metadata is immutable', () {
      final entry = logger.log(
        message: 'Metadata test',
        metadata: {'requestId': '123'},
      );

      expect(() => entry.metadata['requestId'] = '456', throwsUnsupportedError);
    });

    test('history is immutable', () {
      logger.info('Test');

      expect(() => logger.entries.clear(), throwsUnsupportedError);
    });

    test('does not accept logging after disposal', () async {
      await logger.dispose();

      expect(() => logger.info('After disposal'), throwsStateError);
    });

    test('identifies error severity correctly', () {
      expect(LogLevelEnum.debug.isError, false);
      expect(LogLevelEnum.info.isError, false);
      expect(LogLevelEnum.warning.isError, false);
      expect(LogLevelEnum.error.isError, true);
      expect(LogLevelEnum.critical.isError, true);
      expect(LogLevelEnum.fatal.isError, true);
    });
  });
}
