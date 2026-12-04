import 'dart:async';
import 'dart:collection';

import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';
import 'package:logger/core/logging/domain/enums/log_category_enum.dart';
import 'package:logger/core/logging/domain/enums/log_level_enum.dart';
import 'package:uuid/uuid.dart';

class AppLoggerService {
  AppLoggerService({this.maxEntries = 10000}) : assert(maxEntries > 0);

  final int maxEntries;

  final Uuid _uuid = const Uuid();

  final Queue<LogEntryEntities> _buffer = Queue<LogEntryEntities>();

  final StreamController<LogEntryEntities> _controller =
      StreamController<LogEntryEntities>.broadcast();

  bool _disposed = false;

  List<LogEntryEntities> get entries => List.unmodifiable(_buffer);

  Stream<LogEntryEntities> get stream => _controller.stream;

  int get length => _buffer.length;

  LogEntryEntities log({
    required String message,
    LogLevelEnum level = LogLevelEnum.info,
    LogCategoryEnum category = LogCategoryEnum.developer,
    String? tag,
    String? source,
    Object? error,
    StackTrace? stackTrace,
    String? projectId,
    String? deviceId,
    String? sessionId,
    String? correlationId,
    Map<String, Object?> metadata = const {},
  }) {
    if (_disposed) {
      throw StateError('Logger has been disposed.');
    }

    final entry = LogEntryEntities(
      id: _uuid.v4(),
      timestamp: DateTime.now().toUtc(),
      level: level,
      category: category,
      message: message,
      tag: tag,
      source: source,
      error: error?.toString(),
      stackTrace: stackTrace?.toString(),
      projectId: projectId,
      deviceId: deviceId,
      sessionId: sessionId,
      correlationId: correlationId,
      metadata: Map.unmodifiable(metadata),
    );

    if (_buffer.length >= maxEntries) {
      _buffer.removeFirst();
    }

    _buffer.addLast(entry);

    _controller.add(entry);

    return entry;
  }

  LogEntryEntities trace(String message, {String? tag}) {
    return log(message: message, level: LogLevelEnum.trace, tag: tag);
  }

  LogEntryEntities debug(String message, {String? tag}) {
    return log(message: message, level: LogLevelEnum.debug, tag: tag);
  }

  LogEntryEntities info(String message, {String? tag}) {
    return log(message: message, level: LogLevelEnum.info, tag: tag);
  }

  LogEntryEntities warning(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    return log(
      message: message,
      level: LogLevelEnum.warning,
      tag: tag,
      error: error,
      stackTrace: stackTrace,
    );
  }

  LogEntryEntities error(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    return log(
      message: message,
      level: LogLevelEnum.error,
      tag: tag,
      error: error,
      stackTrace: stackTrace,
    );
  }

  LogEntryEntities critical(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    return log(
      message: message,
      level: LogLevelEnum.critical,
      tag: tag,
      error: error,
      stackTrace: stackTrace,
    );
  }

  LogEntryEntities fatal(
    String message, {
    String? tag,
    String? source,
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> metadata = const {},
  }) {
    return log(
      message: message,
      level: LogLevelEnum.fatal,
      tag: tag,
      source: source,
      error: error,
      stackTrace: stackTrace,
      metadata: metadata,
    );
  }

  void clearMemory() {
    _buffer.clear();
  }

  Future<void> dispose() async {
    if (_disposed) return;

    _disposed = true;

    await _controller.close();

    _buffer.clear();
  }
}
