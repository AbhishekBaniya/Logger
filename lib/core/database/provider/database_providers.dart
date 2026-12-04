import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/core/database/app_database.dart';
import 'package:logger/core/database/database_connection.dart';
import 'package:logger/core/security/encryption_service.dart';
import 'package:logger/core/security/secure_key_manager.dart';

final secureKeyManagerProvider = Provider<SecureKeyManager>((ref) {
  return SecureKeyManager();
});

final encryptionServiceProvider = Provider<EncryptionService>((ref) {
  return const EncryptionService();
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(
    connection: AppDatabaseConnection(
      keyManager: ref.watch(secureKeyManagerProvider),
      encryptionService: ref.watch(encryptionServiceProvider),
    ),
  );

  ref.onDispose(() {
    unawaited(database.close());
  });

  return database;
});
