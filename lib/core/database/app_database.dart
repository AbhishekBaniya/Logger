import 'package:drift/drift.dart';
import 'package:logger/core/database/migrations/database_migrations.dart';

import 'database_connection.dart';

part 'app_database.g.dart';
part 'tables/device_table.dart';
part 'tables/log_entries_table.dart';
part 'tables/log_retention_settings_table.dart';
part 'tables/projects_table.dart';
part 'tables/sync_queue_table.dart';

@DriftDatabase(
  tables: [LogEntries, Projects, Devices, SyncQueue, LogRetentionSettings],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({required AppDatabaseConnection connection})
    : super(connection.openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();

      await const DatabaseMigrations().migrate(
        this,
        from: 1,
        to: schemaVersion,
      );
    },
    onUpgrade: (migrator, from, to) async {
      await const DatabaseMigrations().migrate(this, from: from, to: to);
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );
}
