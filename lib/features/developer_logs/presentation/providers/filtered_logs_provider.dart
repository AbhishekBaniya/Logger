import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/core/logging/presentation/providers/logger_providers.dart';

import 'log_filter_provider.dart';

final filteredLogsProvider = Provider((ref) {
  final entries = ref.watch(logHistoryProvider);
  final filter = ref.watch(logFilterProvider);

  final query = filter.searchQuery.trim().toLowerCase();

  return entries
      .where((entry) {
        if (filter.selectedLevel != null &&
            entry.level != filter.selectedLevel) {
          return false;
        }

        if (filter.showOnlyErrors && !entry.level.isError) {
          return false;
        }

        if (query.isNotEmpty) {
          final searchable = [
            entry.message,
            entry.tag ?? '',
            entry.source ?? '',
            entry.error ?? '',
            entry.stackTrace ?? '',
          ].join(' ').toLowerCase();

          if (!searchable.contains(query)) {
            return false;
          }
        }

        return true;
      })
      .toList(growable: false);
});
