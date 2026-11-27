import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class CryptoException implements Exception {
  const CryptoException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Provides AES-256-GCM encryption and PBKDF2-HMAC-SHA256 key derivation.
class CryptoService {
  CryptoService({int pbkdf2Iterations = 100000})
    : _pbkdf2Iterations = pbkdf2Iterations;

  final int _pbkdf2Iterations;
  final AesGcm _cipher = AesGcm.with256bits();
  final Random _random = Random.secure();

  Uint8List _randomBytes(int length) {
    return Uint8List.fromList(
      List<int>.generate(length, (_) => _random.nextInt(256)),
    );
  }

  Future<SecretKey> _deriveKey(String password, List<int> salt) async {
    final kdf = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: _pbkdf2Iterations,
      bits: 256,
    );
    return kdf.deriveKeyFromPassword(password: password, nonce: salt);
  }

  /// Encrypts [plainBytes] using [password] and returns an encoded UTF-8 JSON envelope.
  Future<Uint8List> encryptBytes(Uint8List plainBytes, String password) async {
    if (password.isEmpty) {
      throw const CryptoException('كلمة مرور التشفير لا يمكن أن تكون فارغة');
    }
    final salt = _randomBytes(16);
    final nonce = _randomBytes(12);
    final key = await _deriveKey(password, salt);

    final secretBox = await _cipher.encrypt(
      plainBytes,
      secretKey: key,
      nonce: nonce,
    );

    final envelope = <String, dynamic>{
      'v': 1,
      'alg': 'AES-256-GCM',
      'kdf': 'PBKDF2-HMAC-SHA256',
      'iter': _pbkdf2Iterations,
      'salt': base64Encode(salt),
      'nonce': base64Encode(secretBox.nonce),
      'mac': base64Encode(secretBox.mac.bytes),
      'data': base64Encode(secretBox.cipherText),
    };

    return Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
  }

  /// Decrypts an envelope produced by [encryptBytes] using [password].
  Future<Uint8List> decryptBytes(
    Uint8List encryptedBytes,
    String password,
  ) async {
    try {
      final raw = utf8.decode(encryptedBytes);
      final envelope = jsonDecode(raw) as Map<String, dynamic>;
      if (envelope['v'] != 1) {
        throw const CryptoException('إصدار الملف المشفر غير مدعوم');
      }
      final salt = base64Decode(envelope['salt'] as String);
      final nonce = base64Decode(envelope['nonce'] as String);
      final macBytes = base64Decode(envelope['mac'] as String);
      final cipherText = base64Decode(envelope['data'] as String);
      final iterations = (envelope['iter'] as num?)?.toInt() ?? _pbkdf2Iterations;

      final kdf = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iterations,
        bits: 256,
      );
      final key = await kdf.deriveKeyFromPassword(
        password: password,
        nonce: salt,
      );

      final box = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));
      final clear = await _cipher.decrypt(box, secretKey: key);
      return Uint8List.fromList(clear);
    } on SecretBoxAuthenticationError {
      throw const CryptoException('كلمة المرور غير صحيحة أو الملف تالف');
    } on FormatException {
      throw const CryptoException('تنسيق الملف المشفر غير صالح');
    }
  }

  /// Generates a random hex token of [byteLength] bytes.
  String generateRandomHex(int byteLength) {
    final bytes = _randomBytes(byteLength);
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}
