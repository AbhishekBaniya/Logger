import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/core/logging/presentation/pages/live_logs_page.dart';
import 'package:logger/core/logging/presentation/providers/logger_providers.dart';
import 'package:logger/core/resources/app_breakpoints.dart';
import 'package:logger/core/resources/themes/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_framework/responsive_framework.dart';

class LoggerApp extends ConsumerWidget {
  const LoggerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Initialize the logger provider before the screen needs it.
    ref.watch(appLoggerProvider);

    return MaterialApp(
      title: 'Logger',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      builder: (context, child) {
        return ResponsiveBreakpoints.builder(
          child: child!,
          breakpoints: AppBreakpoints.values,
        );
      },
      home: const LiveLogsPage(),
    );
  }
}
