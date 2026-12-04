part of '../app_database.dart';

@DataClassName('LogRetentionSettingRecord')
class LogRetentionSettings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();

  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  IntColumn get retentionDays => integer().withDefault(const Constant(30))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  String get tableName => 'log_retention_settings';
}
