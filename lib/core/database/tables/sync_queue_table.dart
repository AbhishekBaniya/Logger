part of '../app_database.dart';

@DataClassName('SyncQueueRecord')
class SyncQueue extends Table {
  TextColumn get id => text()();

  TextColumn get entityType => text()();

  TextColumn get entityId => text()();

  TextColumn get operation => text()();

  TextColumn get payloadJson => text()();

  IntColumn get status => integer().withDefault(const Constant(0))();

  IntColumn get attempts => integer().withDefault(const Constant(0))();

  IntColumn get createdAtUtcMs => integer()();

  IntColumn get nextAttemptAtUtcMs => integer().nullable()();

  TextColumn get lastError => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  String get tableName => 'sync_queue';
}
