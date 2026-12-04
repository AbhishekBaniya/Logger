import 'package:equatable/equatable.dart';
import 'package:logger/core/logging/domain/enums/log_category_enum.dart';
import 'package:logger/core/logging/domain/enums/log_level_enum.dart';

class LogEntryEntities extends Equatable {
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

  const LogEntryEntities({
    required this.id,
    required this.timestamp,
    required this.level,
    required this.category,
    required this.message,
    this.tag,
    this.source,
    this.error,
    this.stackTrace,
    this.projectId,
    this.deviceId,
    this.sessionId,
    this.correlationId,
    this.metadata = const {},
  });

  @override
  List<Object?> get props => [
    id,
    timestamp,
    level,
    category,
    message,
    tag,
    source,
    error,
    stackTrace,
    projectId,
    deviceId,
    sessionId,
    correlationId,
    metadata,
  ];
}
