import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/core/applications/services/log_retention_scheduler_service.dart';

void main() {
  group('LogRetentionScheduler', () {
    test('runs cleanup immediately when started', () {
      fakeAsync((async) {
        var cleanupCount = 0;

        final scheduler = LogRetentionSchedulerService(
          onCleanup: () async {
            cleanupCount++;
          },
        );

        scheduler.start();

        expect(cleanupCount, 1);

        scheduler.dispose();
      });
    });

    test('runs cleanup after each configured interval', () {
      fakeAsync((async) {
        var cleanupCount = 0;

        final scheduler = LogRetentionSchedulerService(
          interval: const Duration(hours: 24),
          onCleanup: () async {
            cleanupCount++;
          },
        );

        scheduler.start();

        expect(cleanupCount, 1);

        async.elapse(const Duration(hours: 24));
        expect(cleanupCount, 2);

        async.elapse(const Duration(hours: 24));
        expect(cleanupCount, 3);

        scheduler.dispose();
      });
    });

    test('does not create duplicate timers when started twice', () {
      fakeAsync((async) {
        var cleanupCount = 0;

        final scheduler = LogRetentionSchedulerService(
          interval: const Duration(hours: 1),
          onCleanup: () async {
            cleanupCount++;
          },
        );

        scheduler.start();
        scheduler.start();

        expect(cleanupCount, 1);

        async.elapse(const Duration(hours: 1));

        expect(cleanupCount, 2);

        scheduler.dispose();
      });
    });

    test('does not run cleanup after disposal', () {
      fakeAsync((async) {
        var cleanupCount = 0;

        final scheduler = LogRetentionSchedulerService(
          interval: const Duration(hours: 1),
          onCleanup: () async {
            cleanupCount++;
          },
        );

        scheduler.start();

        expect(cleanupCount, 1);

        scheduler.dispose();

        async.elapse(const Duration(hours: 2));

        expect(cleanupCount, 1);
      });
    });

    test('does not restart after disposal', () {
      fakeAsync((async) {
        var cleanupCount = 0;

        final scheduler = LogRetentionSchedulerService(
          onCleanup: () async {
            cleanupCount++;
          },
        );

        scheduler.start();
        scheduler.dispose();
        scheduler.start();

        expect(cleanupCount, 1);
      });
    });

    test('rejects zero or negative intervals', () {
      expect(
        () => LogRetentionSchedulerService(
          interval: Duration.zero,
          onCleanup: () async {},
        ),
        throwsArgumentError,
      );

      expect(
        () => LogRetentionSchedulerService(
          interval: const Duration(seconds: -1),
          onCleanup: () async {},
        ),
        throwsArgumentError,
      );
    });
  });
}
