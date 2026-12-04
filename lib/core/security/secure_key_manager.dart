import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureKeyManager {
  SecureKeyManager({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _databaseKey = 'devlog_database_encryption_key';

  final FlutterSecureStorage _storage;

  Future<String> getOrCreateDatabaseKey() async {
    final existingKey = await _storage.read(key: _databaseKey);

    if (existingKey != null && existingKey.isNotEmpty) {
      return existingKey;
    }

    final key = _generateKey();

    await _storage.write(key: _databaseKey, value: await key);

    return key;
  }

  Future<String> _generateKey() async {
    final random = Random.secure();

    final bytes = List<int>.generate(32, (_) => random.nextInt(256));

    return base64UrlEncode(bytes);
  }

  Future<void> deleteDatabaseKey() async {
    await _storage.delete(key: _databaseKey);
  }
}
