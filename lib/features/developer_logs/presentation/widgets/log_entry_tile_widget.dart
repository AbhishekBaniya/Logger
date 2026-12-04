import 'package:logger/core/logging/domain/entities/log_entry_entities.dart';
import 'package:logger/core/logging/domain/enums/log_level_enum.dart';
import 'package:logger/core/resources/colors/app_colors.dart';
import 'package:logger/core/resources/dims/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

class LogEntryTileWidget extends StatelessWidget {
  const LogEntryTileWidget({required this.entry, super.key});

  final LogEntryEntities entry;

  Color get levelColor => switch (entry.level) {
    LogLevelEnum.trace => AppColors.trace,
    LogLevelEnum.debug => AppColors.debug,
    LogLevelEnum.info => AppColors.info,
    LogLevelEnum.notice => AppColors.notice,
    LogLevelEnum.warning => AppColors.warning,
    LogLevelEnum.error => AppColors.error,
    LogLevelEnum.critical => AppColors.critical,
    LogLevelEnum.fatal => AppColors.fatal,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final time = entry.timestamp.toLocal();

    final formattedTime =
        '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}:'
        '${time.second.toString().padLeft(2, '0')}';

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      leading: Container(
        width: 5,
        height: 42,
        decoration: BoxDecoration(
          color: levelColor,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      title: Text(
        entry.message ?? 'N/A',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            _MetaText(text: entry.level.label, color: levelColor),
            _MetaText(text: formattedTime),
            if (entry.tag != null) _MetaText(text: entry.tag!),
            _MetaText(text: entry.category.label),
          ],
        ),
      ),
      onTap: () {
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => LogDetailsSheet(entry: entry),
        );
      },
    );
  }
}

class _MetaText extends StatelessWidget {
  const _MetaText({required this.text, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class LogDetailsSheet extends StatelessWidget {
  const LogDetailsSheet({required this.entry, super.key});

  final LogEntryEntities entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(entry.level.label, style: theme.textTheme.titleLarge),
              const SizedBox(height: AppSpacing.lg),
              Text('Message', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xs),
              SelectableText(entry.message ?? "N/A"),
              if (entry.error != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Text('Error', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                SelectableText(entry.error!),
              ],
              if (entry.stackTrace != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Text('Stack trace', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                SelectableText(
                  entry.stackTrace!,
                  style: theme.textTheme.bodySmall,
                ),
              ],
              if (entry.metadata.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Text('Metadata', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                SelectableText(entry.metadata.toString()),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
