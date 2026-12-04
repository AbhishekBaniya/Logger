import 'package:drift/drift.dart';

class DatabaseMigrations {
  const DatabaseMigrations();

  Future<void> migrate(
    GeneratedDatabase database, {
    required int from,
    required int to,
  }) async {
    if (from < 2 && to >= 2) {
      await database.customStatement('''
        CREATE INDEX IF NOT EXISTS idx_log_entries_timestamp_id
        ON log_entries (timestamp_utc_ms DESC, id DESC);
      ''');
    }

    if (from < 3 && to >= 3) {
      await database.customStatement('''
        CREATE TABLE IF NOT EXISTS log_retention_settings (
          id INTEGER NOT NULL DEFAULT 1,
          enabled INTEGER NOT NULL DEFAULT 1,
          retention_days INTEGER NOT NULL DEFAULT 30,
          PRIMARY KEY (id)
        );
      ''');
    }
  }
}
