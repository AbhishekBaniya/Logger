import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:logger/core/database/app_database.dart';
import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';
import 'package:logger/core/logging/domain/enums/log_category_enum.dart';
import 'package:logger/core/logging/domain/enums/log_level_enum.dart';

class LogModel {
  const LogModel({
    required this.id,
    required this.timestamp,
    required this.level,
    required this.category,
    required this.message,
    required this.tag,
    required this.source,
    required this.error,
    required this.stackTrace,
    required this.projectId,
    required this.deviceId,
    required this.sessionId,
    required this.correlationId,
    required this.metadata,
  });

  final String id;
  final DateTime timestamp;
  final LogLevelEnum level;
  final LogCategoryEnum category;
  final String? message;
  final String? tag;
  final String? source;
  final String? error;
  final String? stackTrace;
  final String? projectId;
  final String? deviceId;
  final String? sessionId;
  final String? correlationId;
  final Map<String, Object?> metadata;

  factory LogModel.fromEntity(LogEntryEntities entity) {
    return LogModel(
      id: entity.id,
      timestamp: entity.timestamp,
      level: entity.level,
      category: entity.category,
      message: entity.message,
      tag: entity.tag,
      source: entity.source,
      error: entity.error,
      stackTrace: entity.stackTrace,
      projectId: entity.projectId,
      deviceId: entity.deviceId,
      sessionId: entity.sessionId,
      correlationId: entity.correlationId,
      metadata: entity.metadata,
    );
  }

  factory LogModel.fromRecord(LogEntryRecord record) {
    return LogModel(
      id: record.id,
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        record.timestampUtcMs,
        isUtc: true,
      ),
      level: _levelFromPriority(record.level),
      category: _categoryFromName(record.category),
      message: record.message,
      tag: record.tag,
      source: record.source,
      error: record.error,
      stackTrace: record.stackTrace,
      projectId: record.projectId,
      deviceId: record.deviceId,
      sessionId: record.sessionId,
      correlationId: record.correlationId,
      metadata: _decodeMetadata(record.metadataJson),
    );
  }

  LogEntryEntities toEntity() {
    return LogEntryEntities(
      id: id,
      timestamp: timestamp,
      level: level,
      category: category,
      message: message,
      tag: tag,
      source: source,
      error: error,
      stackTrace: stackTrace,
      projectId: projectId,
      deviceId: deviceId,
      sessionId: sessionId,
      correlationId: correlationId,
      metadata: metadata,
    );
  }

  LogEntriesCompanion toCompanion() {
    return LogEntriesCompanion(
      id: Value(id),
      timestampUtcMs: Value(timestamp.toUtc().millisecondsSinceEpoch),
      level: Value(level.priority),
      category: Value(category.name),
      message: Value(message),
      tag: Value(tag),
      source: Value(source),
      error: Value(error),
      stackTrace: Value(stackTrace),
      projectId: Value(projectId),
      deviceId: Value(deviceId),
      sessionId: Value(sessionId),
      correlationId: Value(correlationId),
      metadataJson: Value(jsonEncode(metadata)),
    );
  }

  static LogLevelEnum _levelFromPriority(int? priority) {
    if (priority == null) {
      throw const FormatException(
        'Log level is missing from a persisted log entry.',
      );
    }

    for (final level in LogLevelEnum.values) {
      if (level.priority == priority) {
        return level;
      }
    }

    throw FormatException('Unknown log level priority: $priority');
  }

  static LogCategoryEnum _categoryFromName(String name) {
    for (final category in LogCategoryEnum.values) {
      if (category.name == name) {
        return category;
      }
    }

    throw FormatException('Unknown log category: $name');
  }

  static Map<String, Object?> _decodeMetadata(String json) {
    try {
      final decoded = jsonDecode(json);

      if (decoded is Map<String, dynamic>) {
        return Map<String, Object?>.from(decoded);
      }
    } on FormatException {
      // Invalid metadata is treated as empty metadata.
    }

    return const {};
  }
}
