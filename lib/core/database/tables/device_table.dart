part of '../app_database.dart';

@DataClassName('DeviceRecord')
class Devices extends Table {
  TextColumn get id => text()();

  TextColumn get fingerprintHash => text().unique()();

  TextColumn get deviceName => text()();

  TextColumn get platform => text()();

  TextColumn get osVersion => text().nullable()();

  TextColumn get appVersion => text().nullable()();

  IntColumn get firstSeenAtUtcMs => integer()();

  IntColumn get lastSeenAtUtcMs => integer()();

  BoolColumn get isCurrent => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  String get tableName => 'devices';
}
