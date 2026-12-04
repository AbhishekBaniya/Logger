/*
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../security/encryption_service.dart';
import '../security/secure_key_manager.dart';

class AppDatabaseConnection {
  AppDatabaseConnection({
    required this.keyManager,
    required this.encryptionService,
  });

  final SecureKeyManager keyManager;
  final EncryptionService encryptionService;

  QueryExecutor openConnection() {
    return LazyDatabase(() async {
      final directory = await getApplicationSupportDirectory();

      final databasePath = p.join(directory.path, 'devlog_encrypted.sqlite');

      final secret = await keyManager.getOrCreateDatabaseKey();

      final cipherKey = encryptionService.toSqlCipherKey(secret);

      return NativeDatabase.createInBackground(
        File(databasePath),
        setup: (database) {
          database.execute('PRAGMA key = "$cipherKey";');
          database.execute('PRAGMA foreign_keys = ON;');
          database.execute('PRAGMA cipher_memory_security = ON;');
        },
      );
    });
  }
}
*/
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../security/encryption_service.dart';
import '../security/secure_key_manager.dart';

class AppDatabaseConnection {
  AppDatabaseConnection({
    required this.keyManager,
    required this.encryptionService,
    this.databaseFile,
  });

  final SecureKeyManager keyManager;
  final EncryptionService encryptionService;

  /// Optional file injection for integration tests.
  /// Production uses the application support directory.
  final File? databaseFile;

  QueryExecutor openConnection() {
    return LazyDatabase(() async {
      final file =
          databaseFile ??
          File(
            p.join(
              (await getApplicationSupportDirectory()).path,
              'devlog_encrypted.sqlite',
            ),
          );

      await file.parent.create(recursive: true);

      final secret = await keyManager.getOrCreateDatabaseKey();
      final cipherKey = encryptionService.toSqlCipherKey(secret);

      return NativeDatabase.createInBackground(
        file,
        setup: (database) {
          // Must be configured before setting the key.
          database.execute("PRAGMA cipher = 'sqlcipher';");
          database.execute('PRAGMA key = "$cipherKey";');
          database.execute('PRAGMA foreign_keys = ON;');
          database.execute('PRAGMA cipher_memory_security = ON;');
        },
      );
    });
  }
}
