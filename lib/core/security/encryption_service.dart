import 'dart:convert';

import 'package:crypto/crypto.dart';

class EncryptionService {
  const EncryptionService();

  /// Converts the stored secret into a SQLCipher-compatible hex key.
  ///
  /// The SQLCipher raw-key format is:
  /// x' followed by 64 hexadecimal characters.
  String toSqlCipherKey(String secret) {
    final bytes = utf8.encode(secret);
    final digest = sha256.convert(bytes);

    return "x'${digest.toString()}'";
  }

  String fingerprint(String value) {
    return sha256.convert(utf8.encode(value)).toString();
  }
}
