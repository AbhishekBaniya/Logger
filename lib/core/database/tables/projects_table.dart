part of '../app_database.dart';

@DataClassName('ProjectRecord')
class Projects extends Table {
  TextColumn get id => text()();

  TextColumn get name => text().withLength(min: 1, max: 150)();

  TextColumn get description => text().nullable()();

  IntColumn get colorValue => integer().nullable()();

  IntColumn get createdAtUtcMs => integer()();

  IntColumn get updatedAtUtcMs => integer()();

  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  String get tableName => 'projects';
}
