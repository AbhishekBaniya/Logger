part of '../app_database.dart';

@DataClassName('LogEntryRecord')
class LogEntries extends Table {
  TextColumn get id => text()();

  IntColumn get timestampUtcMs => integer()();

  // Store the enum priority.
  IntColumn get level => integer().nullable()();

  // Store the enum name.
  TextColumn get category => text()();

  TextColumn get message => text().nullable()();

  TextColumn get tag => text().nullable()();

  TextColumn get source => text().nullable()();

  TextColumn get error => text().nullable()();

  TextColumn get stackTrace => text().nullable()();

  TextColumn get projectId => text().nullable()();

  TextColumn get deviceId => text().nullable()();

  TextColumn get sessionId => text().nullable()();

  TextColumn get correlationId => text().nullable()();

  TextColumn get metadataJson => text().withDefault(const Constant('{}'))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  String get tableName => 'log_entries';
}
