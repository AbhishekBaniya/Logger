import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logger/core/database/app_database.dart';
import 'package:logger/core/database/database_connection.dart';
import 'package:logger/core/logging/data/datasources/log_local_data_source.dart';
import 'package:logger/core/logging/data/repositories/log_repository_impl.dart';
import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';
import 'package:logger/core/logging/domain/enums/log_category_enum.dart';
import 'package:logger/core/logging/domain/enums/log_level_enum.dart';
import 'package:logger/core/security/encryption_service.dart';
import 'package:logger/core/security/secure_key_manager.dart';

class PerformanceTestKeyManager extends SecureKeyManager {
  @override
  Future<String> getOrCreateDatabaseKey() async {
    return 'pagination-performance-test-key';
  }
}

void main() {
  late Directory temporaryDirectory;
  late AppDatabase database;
  late LogRepositoryImpl repository;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'devlog_pagination_performance_',
    );

    database = AppDatabase(
      connection: AppDatabaseConnection(
        keyManager: PerformanceTestKeyManager(),
        encryptionService: const EncryptionService(),
        databaseFile: File('${temporaryDirectory.path}/performance.sqlite'),
      ),
    );

    repository = LogRepositoryImpl(LogLocalDataSource(database));
  });

  tearDown(() async {
    await database.close();

    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test('benchmarks first-page and cursor-page retrieval', () async {
    const totalEntries = 10000;
    const pageSize = 100;

    final baseTimestamp = DateTime.utc(2026, 12, 1);

    final entries = List.generate(totalEntries, (index) {
      return LogEntryEntities(
        id: 'performance-log-${index.toString().padLeft(6, '0')}',
        timestamp: baseTimestamp.add(Duration(milliseconds: index)),
        level: LogLevelEnum.info,
        category: LogCategoryEnum.developer,
        message: 'Performance test log $index',
      );
    });

    final insertionWatch = Stopwatch()..start();

    await repository.saveAll(entries);

    insertionWatch.stop();

    final firstPageWatch = Stopwatch()..start();

    final firstPage = await repository.getRecent(limit: pageSize);

    firstPageWatch.stop();

    expect(firstPage, hasLength(pageSize));

    final cursor = firstPage.last.id;

    final cursorPageWatch = Stopwatch()..start();

    final secondPage = await repository.getRecent(
      limit: pageSize,
      cursor: cursor,
    );

    cursorPageWatch.stop();

    expect(secondPage, hasLength(pageSize));

    expect(
      firstPage
          .map((entry) => entry.id)
          .toSet()
          .intersection(secondPage.map((entry) => entry.id).toSet()),
      isEmpty,
    );

    // ignore: avoid_print
    print('''
Pagination performance:
  Entries: $totalEntries
  Page size: $pageSize
  Insert duration: ${insertionWatch.elapsedMilliseconds} ms
  First page: ${firstPageWatch.elapsedMicroseconds} µs
  Cursor page: ${cursorPageWatch.elapsedMicroseconds} µs
''');
  });
}
