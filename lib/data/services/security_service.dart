import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'crypto_service.dart';

/// Represents the current lock state of the application.
class SecurityStatus {
  const SecurityStatus({
    required this.lockEnabled,
    required this.biometricsEnabled,
    required this.biometricsAvailable,
    required this.mustChangePassword,
    required this.hasRecoveryKey,
  });

  final bool lockEnabled;
  final bool biometricsEnabled;
  final bool biometricsAvailable;
  final bool mustChangePassword;
  final bool hasRecoveryKey;
}

/// Manages app lock password, biometrics, and encrypted recovery passkeys.
class SecurityService {
  SecurityService({
    FlutterSecureStorage? secureStorage,
    LocalAuthentication? localAuth,
    CryptoService? cryptoService,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _localAuth = localAuth ?? LocalAuthentication(),
       _crypto = cryptoService ?? CryptoService();

  final FlutterSecureStorage _secureStorage;
  final LocalAuthentication _localAuth;
  final CryptoService _crypto;

  static const _kLockEnabled = 'sec_lock_enabled';
  static const _kBioEnabled = 'sec_bio_enabled';
  static const _kMustChangePassword = 'sec_must_change_pw';
  static const _kPwHash = 'sec_pw_hash';
  static const _kPwSalt = 'sec_pw_salt';
  static const _kRecoveryHash = 'sec_recovery_hash';
  static const _kRecoveryWrapKey = 'sec_recovery_wrap_key';

  Future<void> _writeSecret(String key, String value) async {
    try {
      await _secureStorage.write(key: key, value: value);
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    }
  }

  Future<String?> _readSecret(String key) async {
    try {
      final v = await _secureStorage.read(key: key);
      if (v != null) return v;
    } catch (_) {
      // Fallback below
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  Future<void> _deleteSecret(String key) async {
    try {
      await _secureStorage.delete(key: key);
    } catch (_) {
      // Fallback below
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  String _hashWithSalt(String secret, String salt) {
    final bytes = utf8.encode('$salt::$secret');
    return sha256.convert(bytes).toString();
  }

  Future<bool> isBiometricsAvailable() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck || isSupported;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<SecurityStatus> getStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final lockEnabled = prefs.getBool(_kLockEnabled) ?? false;
    final bioEnabled = prefs.getBool(_kBioEnabled) ?? false;
    final mustChange = prefs.getBool(_kMustChangePassword) ?? false;
    final recoveryHash = await _readSecret(_kRecoveryHash);
    final bioAvailable = await isBiometricsAvailable();

    return SecurityStatus(
      lockEnabled: lockEnabled,
      biometricsEnabled: bioEnabled,
      biometricsAvailable: bioAvailable,
      mustChangePassword: mustChange,
      hasRecoveryKey: recoveryHash != null && recoveryHash.isNotEmpty,
    );
  }

  Future<void> setPasswordLock(
    String password, {
    bool? enableBiometrics,
  }) async {
    final salt = _crypto.generateRandomHex(16);
    final hash = _hashWithSalt(password, salt);
    await _writeSecret(_kPwSalt, salt);
    await _writeSecret(_kPwHash, hash);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLockEnabled, true);
    await prefs.setBool(_kMustChangePassword, false);
    if (enableBiometrics != null) {
      await prefs.setBool(_kBioEnabled, enableBiometrics);
    }
  }

  Future<void> setBiometricsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kBioEnabled, enabled);
  }

  Future<void> disableLock() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLockEnabled, false);
    await prefs.setBool(_kBioEnabled, false);
    await prefs.setBool(_kMustChangePassword, false);
    await _deleteSecret(_kPwHash);
    await _deleteSecret(_kPwSalt);
  }

  Future<bool> verifyPassword(String password) async {
    final salt = await _readSecret(_kPwSalt);
    final storedHash = await _readSecret(_kPwHash);
    if (salt == null || storedHash == null) return false;
    return _hashWithSalt(password, salt) == storedHash;
  }

  Future<bool> authenticateWithBiometrics() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'التحقق من الهوية لفتح مكتبتك الشخصية',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }

  /// Creates an encrypted backup recovery passkey file payload.
  /// If [customPassphrase] is provided, the `.rkey` file is encrypted with it;
  /// otherwise it is encrypted using an internal device-bound wrap key stored securely.
  Future<({Uint8List encryptedBytes, String keyId, bool usesCustomPassphrase})>
      generateEncryptedRecoveryKey({String? customPassphrase}) async {
    final rawToken = _crypto.generateRandomHex(32);
    final keyId = _crypto.generateRandomHex(4).toUpperCase();
    final tokenHash = sha256.convert(utf8.encode(rawToken)).toString();
    await _writeSecret(_kRecoveryHash, tokenHash);

    final useCustom =
        customPassphrase != null && customPassphrase.trim().isNotEmpty;
    String wrapSecret;
    if (useCustom) {
      wrapSecret = customPassphrase.trim();
    } else {
      wrapSecret = _crypto.generateRandomHex(24);
      await _writeSecret(_kRecoveryWrapKey, wrapSecret);
    }

    final payload = jsonEncode({
      'type': 'personal_library_recovery_key',
      'keyId': keyId,
      'token': rawToken,
      'createdAt': DateTime.now().toIso8601String(),
      'customProtected': useCustom,
    });

    final encryptedPayload = await _crypto.encryptBytes(
      Uint8List.fromList(utf8.encode(payload)),
      wrapSecret,
    );

    final wrapper = jsonEncode({
      'format': 'PL_RKEY_V1',
      'keyId': keyId,
      'customProtected': useCustom,
      'payload': jsonDecode(utf8.decode(encryptedPayload)),
    });

    return (
      encryptedBytes: Uint8List.fromList(utf8.encode(wrapper)),
      keyId: keyId,
      usesCustomPassphrase: useCustom,
    );
  }

  /// Checks whether the `.rkey` file requires a user passphrase before decrypting.
  bool recoveryKeyRequiresPassphrase(Uint8List fileBytes) {
    final decoded = jsonDecode(utf8.decode(fileBytes)) as Map<String, dynamic>;
    return (decoded['customProtected'] as bool?) ?? false;
  }

  /// Verifies an encrypted `.rkey` file. On success, sets `mustChangePassword = true`
  /// so the app immediately asks the user to choose a new password.
  Future<bool> verifyAndConsumeRecoveryKey(
    Uint8List fileBytes, {
    String? customPassphrase,
  }) async {
    final storedHash = await _readSecret(_kRecoveryHash);
    if (storedHash == null || storedHash.isEmpty) {
      throw const CryptoException('لا يوجد مفتاح استرداد نشط مسجل في التطبيق');
    }

    final wrapper = jsonDecode(utf8.decode(fileBytes)) as Map<String, dynamic>;
    if (wrapper['format'] != 'PL_RKEY_V1') {
      throw const CryptoException('تنسيق ملف مفتاح الاسترداد غير صالح');
    }

    final usesCustom = (wrapper['customProtected'] as bool?) ?? false;
    String secret;
    if (usesCustom) {
      if (customPassphrase == null || customPassphrase.trim().isEmpty) {
        throw const CryptoException('يرجى إدخال عبارة حماية مفتاح الاسترداد');
      }
      secret = customPassphrase.trim();
    } else {
      final storedWrap = await _readSecret(_kRecoveryWrapKey);
      if (storedWrap == null || storedWrap.isEmpty) {
        throw const CryptoException('تعذر العثور على مفتاح فك التشفير المحلي');
      }
      secret = storedWrap;
    }

    final innerBytes = Uint8List.fromList(
      utf8.encode(jsonEncode(wrapper['payload'])),
    );
    final decryptedBytes = await _crypto.decryptBytes(innerBytes, secret);
    final data = jsonDecode(utf8.decode(decryptedBytes)) as Map<String, dynamic>;

    final token = data['token'] as String?;
    if (token == null) return false;
    final tokenHash = sha256.convert(utf8.encode(token)).toString();
    if (tokenHash != storedHash) {
      return false;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kMustChangePassword, true);
    return true;
  }
}
