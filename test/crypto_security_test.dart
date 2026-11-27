import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_library/data/services/crypto_service.dart';
import 'package:personal_library/data/services/security_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CryptoService', () {
    final crypto = CryptoService(pbkdf2Iterations: 1000);

    test('encrypts and decrypts payload with matching password', () async {
      final plain = Uint8List.fromList(utf8.encode('secret library vault 2026'));
      final encrypted = await crypto.encryptBytes(plain, 'StrongPass!123');
      final decrypted = await crypto.decryptBytes(encrypted, 'StrongPass!123');
      expect(utf8.decode(decrypted), 'secret library vault 2026');
    });

    test('throws CryptoException on wrong password', () async {
      final plain = Uint8List.fromList(utf8.encode('secret data'));
      final encrypted = await crypto.encryptBytes(plain, 'CorrectPass');
      expect(
        () => crypto.decryptBytes(encrypted, 'WrongPass'),
        throwsA(isA<CryptoException>()),
      );
    });
  });

  group('SecurityService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('enables password lock, verifies password, and enforces change after recovery key', () async {
      final service = SecurityService(
        cryptoService: CryptoService(pbkdf2Iterations: 1000),
      );

      await service.setPasswordLock('myPass123');
      expect(await service.verifyPassword('myPass123'), isTrue);
      expect(await service.verifyPassword('wrongPass'), isFalse);

      final recovery = await service.generateEncryptedRecoveryKey(
        customPassphrase: 'backup-secret',
      );
      expect(
        service.recoveryKeyRequiresPassphrase(recovery.encryptedBytes),
        isTrue,
      );

      final verified = await service.verifyAndConsumeRecoveryKey(
        recovery.encryptedBytes,
        customPassphrase: 'backup-secret',
      );
      expect(verified, isTrue);

      final statusAfterRecovery = await service.getStatus();
      expect(statusAfterRecovery.mustChangePassword, isTrue);

      await service.setPasswordLock('newPass456');
      final statusAfterChange = await service.getStatus();
      expect(statusAfterChange.mustChangePassword, isFalse);
      expect(await service.verifyPassword('newPass456'), isTrue);
    });
  });
}
