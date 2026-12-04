import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logger/core/applications/services/log_persistence_service.dart';
import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';
import 'package:logger/core/logging/domain/enums/log_category_enum.dart';
import 'package:logger/core/logging/domain/enums/log_level_enum.dart';
import 'package:logger/core/logging/domain/repositories/log_repository.dart';

class FakeLogRepository implements LogRepository {
  final List<LogEntryEntities> savedEntries = [];

  int saveAllCalls = 0;
  int failuresRemaining = 0;
  Completer<void>? saveGate;

  @override
  Future<void> saveAll(List<LogEntryEntities> entries) async {
    saveAllCalls++;

    final gate = saveGate;
    if (gate != null) {
      await gate.future;
    }

    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw StateError('Simulated database failure');
    }

    savedEntries.addAll(entries);
  }

  @override
  Future<void> save(LogEntryEntities entry) async {
    savedEntries.add(entry);
  }

  @override
  Future<List<LogEntryEntities>> getRecent({
    required int limit,
    String? cursor,
  }) async {
    return savedEntries.take(limit).toList();
  }

  @override
  Future<void> delete(String id) async {
    savedEntries.removeWhere((entry) => entry.id == id);
  }

  @override
  Future<int> deleteOlderThan(DateTime cutoff) async {
    final previousLength = savedEntries.length;

    savedEntries.removeWhere((entry) => entry.timestamp.isBefore(cutoff));

    return previousLength - savedEntries.length;
  }

  @override
  Future<void> clear() async {
    savedEntries.clear();
  }
}

LogEntryEntities createEntry(int index) {
  return LogEntryEntities(
    id: 'log-$index',
    timestamp: DateTime.utc(2026, 12, 4, 10, 0, index),
    level: LogLevelEnum.info,
    category: LogCategoryEnum.developer,
    message: 'Test log $index',
  );
}

void main() {
  group('LogPersistenceService', () {
    late StreamController<LogEntryEntities> controller;
    late FakeLogRepository repository;
    late LogPersistenceService service;

    setUp(() {
      controller = StreamController<LogEntryEntities>.broadcast(sync: true);

      repository = FakeLogRepository();

      service = LogPersistenceService(
        loggerStream: controller.stream,
        repository: repository,
        batchSize: 2,
        maxPendingEntries: 4,
        flushInterval: const Duration(seconds: 30),
      );
    });

    tearDown(() async {
      await service.dispose();
      await controller.close();
    });

    test('does not save before the batch threshold', () async {
      controller.add(createEntry(1));

      expect(service.pendingEntries, 1);
      expect(repository.saveAllCalls, 0);

      controller.add(createEntry(2));

      await service.flush();

      expect(repository.savedEntries, hasLength(2));
      expect(service.pendingEntries, 0);
    });

    test('flushes pending entries when the timer fires', () async {
      service = LogPersistenceService(
        loggerStream: controller.stream,
        repository: repository,
        batchSize: 10,
        maxPendingEntries: 20,
        flushInterval: const Duration(milliseconds: 20),
      );

      controller.add(createEntry(1));

      expect(service.pendingEntries, 1);

      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(repository.savedEntries, hasLength(1));
      expect(service.pendingEntries, 0);
    });

    test('keeps the newest entries when the queue is full', () async {
      final gate = Completer<void>();
      repository.saveGate = gate;

      controller.add(createEntry(1));
      controller.add(createEntry(2));

      // The first batch is now being written.
      expect(repository.saveAllCalls, 1);

      // Fill the pending queue and exceed its capacity.
      controller.add(createEntry(3));
      controller.add(createEntry(4));
      controller.add(createEntry(5));
      controller.add(createEntry(6));
      controller.add(createEntry(7));

      expect(service.pendingEntries, 4);
      expect(service.droppedEntries, 1);

      // Always release the blocked write before awaiting completion.
      gate.complete();

      await service.flush();

      expect(repository.savedEntries.map((entry) => entry.id).toList(), [
        'log-1',
        'log-2',
        'log-4',
        'log-5',
        'log-6',
        'log-7',
      ]);

      expect(service.pendingEntries, 0);
    });

    test('restores failed batches for a later retry', () async {
      repository.failuresRemaining = 1;

      controller.add(createEntry(1));

      await service.flush();

      expect(repository.savedEntries, isEmpty);
      expect(service.pendingEntries, 1);
      expect(service.failedFlushes, 1);
      expect(service.lastError, isA<StateError>());

      await service.flush();

      expect(repository.savedEntries, hasLength(1));
      expect(repository.savedEntries.single.id, 'log-1');
      expect(service.pendingEntries, 0);
      expect(service.lastError, isNull);
    });

    test('does not write the same batch concurrently', () async {
      final gate = Completer<void>();
      repository.saveGate = gate;

      controller.add(createEntry(1));
      controller.add(createEntry(2));

      final firstFlush = service.flush();
      final secondFlush = service.flush();

      expect(repository.saveAllCalls, 1);

      gate.complete();

      await Future.wait([firstFlush, secondFlush]);

      expect(repository.saveAllCalls, 1);
      expect(repository.savedEntries, hasLength(2));
    });

    test('disposal retries pending writes up to three times', () async {
      repository.failuresRemaining = 10;

      controller.add(createEntry(1));

      await service.dispose();

      expect(repository.saveAllCalls, 3);
      expect(service.failedFlushes, 3);
      expect(service.pendingEntries, 1);
    });

    test('disposal cancels the stream subscription', () async {
      await service.dispose();

      controller.add(createEntry(1));

      expect(service.pendingEntries, 0);
      expect(repository.savedEntries, isEmpty);
    });

    test('disposal can be called multiple times safely', () async {
      controller.add(createEntry(1));

      await service.dispose();
      await service.dispose();

      expect(repository.savedEntries, hasLength(1));
      expect(service.pendingEntries, 0);
    });
  });
}
