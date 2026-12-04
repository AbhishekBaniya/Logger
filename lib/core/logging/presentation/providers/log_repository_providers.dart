import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/core/database/provider/database_providers.dart';
import 'package:logger/core/logging/data/datasources/log_local_data_source.dart';
import 'package:logger/core/logging/data/repositories/log_repository_impl.dart';
import 'package:logger/core/logging/domain/repositories/log_repository.dart';

final logLocalDataSourceProvider = Provider<LogLocalDataSource>((ref) {
  return LogLocalDataSource(ref.watch(appDatabaseProvider));
});

final logRepositoryProvider = Provider<LogRepository>((ref) {
  return LogRepositoryImpl(ref.watch(logLocalDataSourceProvider));
});
