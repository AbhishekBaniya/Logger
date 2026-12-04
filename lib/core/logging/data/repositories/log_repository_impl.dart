import 'package:logger/core/logging/data/datasources/log_local_data_source.dart';
import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';
import 'package:logger/core/logging/domain/repositories/log_repository.dart';

class LogRepositoryImpl implements LogRepository {
  const LogRepositoryImpl(this._localDataSource);

  final LogLocalDataSource _localDataSource;

  @override
  Future<void> save(LogEntryEntities entry) {
    return _localDataSource.save(entry);
  }

  @override
  Future<void> saveAll(List<LogEntryEntities> entries) {
    return _localDataSource.saveAll(entries);
  }

  @override
  Future<List<LogEntryEntities>> getRecent({
    required int limit,
    String? cursor,
  }) {
    return _localDataSource.getRecent(limit: limit, cursor: cursor);
  }

  @override
  Future<void> delete(String id) {
    return _localDataSource.delete(id);
  }

  @override
  Future<int> deleteOlderThan(DateTime cutoff) {
    return _localDataSource.deleteOlderThan(cutoff);
  }

  @override
  Future<void> clear() {
    return _localDataSource.clear();
  }
}
