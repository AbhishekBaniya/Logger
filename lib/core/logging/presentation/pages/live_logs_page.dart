import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/core/logging/domain/enums/log_level_enum.dart';
import 'package:logger/core/logging/presentation/providers/logger_providers.dart';
import 'package:logger/core/resources/colors/app_colors.dart';
import 'package:logger/core/resources/dims/app_dimensions.dart';
import 'package:logger/core/resources/dims/app_spacing.dart';
import 'package:logger/features/developer_logs/presentation/providers/filtered_logs_provider.dart';
import 'package:logger/features/developer_logs/presentation/providers/log_filter_provider.dart';
import 'package:logger/features/developer_logs/presentation/widgets/log_entry_tile_widget.dart';
import 'package:logger/shared/presentation/widgets/app_stat_card_widget.dart';
import 'package:material_ui/material_ui.dart';

/*import '../../../../core/logging/application/services/app_logger.dart';
import '../../../../core/logging/domain/enums/log_level.dart';
import '../../../../core/logging/presentation/providers/logger_providers.dart';
import '../../../../core/resources/app_colors.dart';
import '../../../../core/resources/app_dimensions.dart';
import '../../../../core/resources/app_spacing.dart';
import '../../../../shared/presentation/widgets/app_stat_card.dart';
import '../providers/filtered_logs_provider.dart';
import '../providers/log_filter_provider.dart';
import '../widgets/log_entry_tile.dart';*/

class LiveLogsPage extends ConsumerWidget {
  const LiveLogsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logger = ref.watch(appLoggerProvider);
    final entries = ref.watch(logHistoryProvider);
    final filteredEntries = ref.watch(filteredLogsProvider);
    final filter = ref.watch(logFilterProvider);

    final errorCount = entries.where((entry) => entry.level.isError).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Developer Console'),
        actions: [
          IconButton(
            tooltip: 'Add test log',
            onPressed: () {
              logger.info('DevLog capture engine is running', tag: 'Bootstrap');
            },
            icon: const Icon(Icons.add_comment_outlined),
          ),
          IconButton(
            tooltip: 'Clear memory',
            onPressed: logger.clearMemory,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
          IconButton(
            tooltip: 'Clear',
            onPressed: () {
              ref.read(logHistoryProvider.notifier).clear();
            },
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 480;

                  final cards = [
                    AppStatCardWidget(
                      title: 'Total logs',
                      value: '${entries.length}',
                      icon: Icons.receipt_long_outlined,
                      color: AppColors.info,
                    ),
                    AppStatCardWidget(
                      title: 'Errors',
                      value: '$errorCount',
                      icon: Icons.error_outline,
                      color: AppColors.error,
                    ),
                  ];

                  return compact
                      ? Column(
                          children: [
                            for (final card in cards) ...[
                              SizedBox(width: double.infinity, child: card),
                              const SizedBox(height: AppSpacing.md),
                            ],
                          ],
                        )
                      : Row(
                          children: [
                            for (var i = 0; i < cards.length; i++) ...[
                              Expanded(child: cards[i]),
                              if (i != cards.length - 1)
                                const SizedBox(width: AppSpacing.md),
                            ],
                          ],
                        );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search logs, tags, errors...',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
                onChanged: (value) {
                  ref.read(logFilterProvider.notifier).updateSearch(value);
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                children: [
                  _FilterChip(
                    label: 'All',
                    selected:
                        filter.selectedLevel == null && !filter.showOnlyErrors,
                    onSelected: () {
                      ref.read(logFilterProvider.notifier).clear();
                    },
                  ),
                  ...LogLevelEnum.values.map((level) {
                    return _FilterChip(
                      label: level.label,
                      selected: filter.selectedLevel == level,
                      onSelected: () {
                        ref
                            .read(logFilterProvider.notifier)
                            .updateLevel(
                              filter.selectedLevel == level ? null : level,
                            );
                      },
                    );
                  }),
                  _FilterChip(
                    label: 'Errors only',
                    selected: filter.showOnlyErrors,
                    onSelected: () {
                      ref
                          .read(logFilterProvider.notifier)
                          .toggleErrors(!filter.showOnlyErrors);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: filteredEntries.isEmpty
                  ? const _EmptyLogs()
                  : ListView.separated(
                      itemCount: filteredEntries.length,
                      itemBuilder: (context, index) {
                        return LogEntryTileWidget(
                          entry:
                              filteredEntries[filteredEntries.length -
                                  1 -
                                  index],
                        );
                      },
                      separatorBuilder: (index, builder) {
                        return const Divider(height: 1);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
      ),
    );
  }
}

class _EmptyLogs extends StatelessWidget {
  const _EmptyLogs();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: AppDimensions.iconLarge * 3,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'No logs found',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Logs will appear here when events are captured.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
