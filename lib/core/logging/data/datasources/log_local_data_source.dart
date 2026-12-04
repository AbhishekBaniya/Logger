import 'package:drift/drift.dart';
import 'package:logger/core/database/app_database.dart';
import 'package:logger/core/database/models/log_model.dart';
import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';

class LogLocalDataSource {
  const LogLocalDataSource(this._database);

  final AppDatabase _database;

  Future<void> save(LogEntryEntities entry) async {
    final model = LogModel.fromEntity(entry);

    await _database
        .into(_database.logEntries)
        .insertOnConflictUpdate(model.toCompanion());
  }

  Future<void> saveAll(List<LogEntryEntities> entries) async {
    if (entries.isEmpty) return;

    final companions = entries
        .map((entry) => LogModel.fromEntity(entry).toCompanion())
        .toList(growable: false);

    await _database.batch((batch) {
      batch.insertAllOnConflictUpdate(_database.logEntries, companions);
    });
  }
  /*Future<void> saveAll(List<LogEntryEntities> entries) async {
    if (entries.isEmpty) return;

    await _database.transaction(() async {
      for (final entry in entries) {
        final model = LogModel.fromEntity(entry);

        await _database
            .into(_database.logEntries)
            .insertOnConflictUpdate(model.toCompanion());
      }
    });
  }*/

  Future<List<LogEntryEntities>> getRecent({
    required int limit,
    String? cursor,
  }) async {
    if (limit <= 0) return const [];

    final query = _database.select(_database.logEntries);

    if (cursor != null && cursor.isNotEmpty) {
      final anchor = await (_database.select(
        _database.logEntries,
      )..where((table) => table.id.equals(cursor))).getSingleOrNull();

      if (anchor == null) return const [];

      query.where(
        (table) =>
            table.timestampUtcMs.isSmallerThanValue(anchor.timestampUtcMs) |
            (table.timestampUtcMs.equals(anchor.timestampUtcMs) &
                table.id.isSmallerThanValue(anchor.id)),
      );
    }

    query
      ..orderBy([
        (table) => OrderingTerm.desc(table.timestampUtcMs),
        (table) => OrderingTerm.desc(table.id),
      ])
      ..limit(limit);

    final records = await query.get();

    return records
        .map(LogModel.fromRecord)
        .map((model) => model.toEntity())
        .toList(growable: false);
  }

  Future<void> delete(String id) async {
    await (_database.delete(
      _database.logEntries,
    )..where((table) => table.id.equals(id))).go();
  }

  Future<void> clear() async {
    await _database.delete(_database.logEntries).go();
  }

  Future<int> deleteOlderThan(DateTime cutoff) async {
    final cutoffUtcMs = cutoff.toUtc().millisecondsSinceEpoch;

    return (_database.delete(_database.logEntries)..where(
          (table) => table.timestampUtcMs.isSmallerThanValue(cutoffUtcMs),
        ))
        .go();
  }
}
