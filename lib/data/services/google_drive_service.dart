import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class DriveBackupEntry {
  const DriveBackupEntry({
    required this.id,
    required this.name,
    required this.modifiedTime,
    required this.sizeBytes,
  });

  final String id;
  final String name;
  final DateTime? modifiedTime;
  final int sizeBytes;
}

class GoogleDriveException implements Exception {
  const GoogleDriveException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Cross-platform (Windows & Android) Google Drive REST v3 client using OAuth2 PKCE
/// with loopback redirect so encrypted `.vault` backups can be uploaded and restored.
class GoogleDriveService {
  GoogleDriveService({
    FlutterSecureStorage? secureStorage,
    http.Client? httpClient,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _http = httpClient ?? http.Client();

  final FlutterSecureStorage _secureStorage;
  final http.Client _http;
  HttpServer? _activeAuthServer;

  static const _kAccessToken = 'gdrive_access_token';
  static const _kRefreshToken = 'gdrive_refresh_token';
  static const _kTokenExpiry = 'gdrive_token_expiry';
  static const _kBackupFolderName = 'PersonalLibraryEncryptedBackups';

  Future<bool> isConnected() async {
    final token = await _read(_kAccessToken);
    final refresh = await _read(_kRefreshToken);
    return (token != null && token.isNotEmpty) ||
        (refresh != null && refresh.isNotEmpty);
  }

  Future<void> disconnect() async {
    await _delete(_kAccessToken);
    await _delete(_kRefreshToken);
    await _delete(_kTokenExpiry);
  }

  Future<String?> _read(String key) async {
    try {
      return await _secureStorage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _write(String key, String value) async {
    try {
      await _secureStorage.write(key: key, value: value);
    } catch (_) {
      // Ignore on unsupported test envs
    }
  }

  Future<void> _delete(String key) async {
    try {
      await _secureStorage.delete(key: key);
    } catch (_) {}
  }

  String _generateCodeVerifier() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  String _codeChallenge(String verifier) {
    final digest = sha256.convert(ascii.encode(verifier));
    return base64UrlEncode(digest.bytes).replaceAll('=', '');
  }

  /// Cancels an in-progress browser sign-in session if active.
  Future<void> cancelPendingSignIn() async {
    await _activeAuthServer?.close(force: true);
    _activeAuthServer = null;
  }

  /// Launches Google OAuth2 consent flow in the user's browser and stores tokens.
  Future<void> signIn({
    required String clientId,
    String clientSecret = '',
  }) async {
    final trimmedId = clientId.trim();
    if (trimmedId.isEmpty) {
      throw const GoogleDriveException(
        'يرجى إدخال معرف عميل Google OAuth (Client ID) أولاً في إعدادات درايف.',
      );
    }

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _activeAuthServer = server;
    final redirectUri = 'http://127.0.0.1:${server.port}/oauth2callback';
    final verifier = _generateCodeVerifier();
    final challenge = _codeChallenge(verifier);
    final state = _generateCodeVerifier().substring(0, 16);

    final authUri = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': trimmedId,
      'redirect_uri': redirectUri,
      'response_type': 'code',
      'scope': 'https://www.googleapis.com/auth/drive.file',
      'code_challenge': challenge,
      'code_challenge_method': 'S256',
      'access_type': 'offline',
      'prompt': 'consent',
      'state': state,
    });

    try {
      final launched = await launchUrl(
        authUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw const GoogleDriveException('تعذر فتح المتصفح لتسجيل الدخول إلى Google');
      }

      String? code;
      String? error;
      await for (final request in server.timeout(const Duration(minutes: 3))) {
        if (request.uri.path == '/oauth2callback') {
          code = request.uri.queryParameters['code'];
          error = request.uri.queryParameters['error'];
          final returnedState = request.uri.queryParameters['state'];
          if (returnedState != state) {
            error = 'invalid_state';
          }

          request.response.statusCode = 200;
          request.response.headers.contentType = ContentType.html;
          final success = error == null && code != null;
          request.response.write(
            '<!DOCTYPE html><html><head><meta charset="utf-8">'
            '<title>Google Drive Auth</title></head>'
            '<body style="font-family:Segoe UI,sans-serif;text-align:center;padding:48px;background:#0f172a;color:#f8fafc;">'
            '<h2>${success ? "تم ربط Google Drive بنجاح! يمكنك إغلاق هذه الصفحة والعودة إلى التطبيق." : "فشل تسجيل الدخول: $error"}</h2>'
            '<p>${success ? "Google Drive connected successfully! You may now return to Personal Library." : "Authentication failed. Please return to the app."}</p>'
            '<script>setTimeout(function(){window.close();}, 1800);</script>'
            '</body></html>',
          );
          await request.response.close();
          break;
        } else {
          request.response.statusCode = 404;
          await request.response.close();
        }
      }

      if (error != null || code == null) {
        throw GoogleDriveException('تم إلغاء تسجيل الدخول أو فشل: ${error ?? "cancelled"}');
      }

      final tokenBody = <String, String>{
        'code': code,
        'client_id': trimmedId,
        'redirect_uri': redirectUri,
        'grant_type': 'authorization_code',
        'code_verifier': verifier,
      };
      if (clientSecret.trim().isNotEmpty) {
        tokenBody['client_secret'] = clientSecret.trim();
      }

      final tokenRes = await _http.post(
        Uri.https('oauth2.googleapis.com', '/token'),
        body: tokenBody,
      );
      if (tokenRes.statusCode != 200) {
        throw GoogleDriveException(
          'فشل الحصول على رمز الوصول من Google: ${tokenRes.body}',
        );
      }

      final data = jsonDecode(tokenRes.body) as Map<String, dynamic>;
      await _saveTokens(data);
    } finally {
      await server.close(force: true);
      if (identical(_activeAuthServer, server)) {
        _activeAuthServer = null;
      }
    }
  }

  Future<void> _saveTokens(Map<String, dynamic> data) async {
    final accessToken = data['access_token'] as String?;
    final refreshToken = data['refresh_token'] as String?;
    final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
    if (accessToken != null) {
      await _write(_kAccessToken, accessToken);
      final expiry = DateTime.now().add(Duration(seconds: expiresIn - 60));
      await _write(_kTokenExpiry, expiry.toIso8601String());
    }
    if (refreshToken != null) {
      await _write(_kRefreshToken, refreshToken);
    }
  }

  Future<String> _getValidAccessToken({
    required String clientId,
    String clientSecret = '',
  }) async {
    final accessToken = await _read(_kAccessToken);
    final expiryStr = await _read(_kTokenExpiry);
    if (accessToken != null && expiryStr != null) {
      final expiry = DateTime.tryParse(expiryStr);
      if (expiry != null && DateTime.now().isBefore(expiry)) {
        return accessToken;
      }
    }

    final refreshToken = await _read(_kRefreshToken);
    if (refreshToken == null || refreshToken.isEmpty) {
      throw const GoogleDriveException('انتهت جلسة Google Drive، يرجى إعادة تسجيل الدخول.');
    }

    final body = <String, String>{
      'client_id': clientId.trim(),
      'refresh_token': refreshToken,
      'grant_type': 'refresh_token',
    };
    if (clientSecret.trim().isNotEmpty) {
      body['client_secret'] = clientSecret.trim();
    }

    final res = await _http.post(
      Uri.https('oauth2.googleapis.com', '/token'),
      body: body,
    );
    if (res.statusCode != 200) {
      throw GoogleDriveException('تعذر تجديد الجلسة: ${res.body}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    await _saveTokens(data);
    return data['access_token'] as String;
  }

  Future<String> _ensureBackupFolderId(String token) async {
    final query = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'q':
          "name = '$_kBackupFolderName' and mimeType = 'application/vnd.google-apps.folder' and trashed = false",
      'fields': 'files(id, name)',
      'spaces': 'drive',
    });

    final res = await _http.get(
      query,
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) {
      throw GoogleDriveException('تعذر الوصول إلى Google Drive: ${res.body}');
    }
    final files =
        (jsonDecode(res.body) as Map<String, dynamic>)['files'] as List<dynamic>;
    if (files.isNotEmpty) {
      return (files.first as Map<String, dynamic>)['id'] as String;
    }

    final createRes = await _http.post(
      Uri.https('www.googleapis.com', '/drive/v3/files'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': _kBackupFolderName,
        'mimeType': 'application/vnd.google-apps.folder',
      }),
    );
    if (createRes.statusCode != 200) {
      throw GoogleDriveException('تعذر إنشاء مجلد النسخ الاحتياطي: ${createRes.body}');
    }
    return (jsonDecode(createRes.body) as Map<String, dynamic>)['id'] as String;
  }

  Future<DriveBackupEntry> uploadEncryptedBackup({
    required Uint8List encryptedBytes,
    required String fileName,
    required String clientId,
    String clientSecret = '',
  }) async {
    final token = await _getValidAccessToken(
      clientId: clientId,
      clientSecret: clientSecret,
    );
    final folderId = await _ensureBackupFolderId(token);

    const boundary = 'pl_vault_multipart_boundary_2026';
    final metadataJson = jsonEncode({
      'name': fileName,
      'parents': [folderId],
      'mimeType': 'application/octet-stream',
    });

    final bodyBuilder = BytesBuilder();
    bodyBuilder.add(utf8.encode('--$boundary\r\n'));
    bodyBuilder.add(
      utf8.encode('Content-Type: application/json; charset=UTF-8\r\n\r\n'),
    );
    bodyBuilder.add(utf8.encode('$metadataJson\r\n'));
    bodyBuilder.add(utf8.encode('--$boundary\r\n'));
    bodyBuilder.add(utf8.encode('Content-Type: application/octet-stream\r\n\r\n'));
    bodyBuilder.add(encryptedBytes);
    bodyBuilder.add(utf8.encode('\r\n--$boundary--\r\n'));

    final uploadUri = Uri.https(
      'www.googleapis.com',
      '/upload/drive/v3/files',
      {'uploadType': 'multipart', 'fields': 'id,name,modifiedTime,size'},
    );

    final res = await _http.post(
      uploadUri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'multipart/related; boundary=$boundary',
      },
      body: bodyBuilder.toBytes(),
    );

    if (res.statusCode != 200) {
      throw GoogleDriveException('فشل رفع النسخة المشفرة إلى Drive: ${res.body}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return DriveBackupEntry(
      id: data['id'] as String,
      name: data['name'] as String,
      modifiedTime: DateTime.tryParse((data['modifiedTime'] as String?) ?? ''),
      sizeBytes: int.tryParse((data['size'] as String?) ?? '') ?? encryptedBytes.length,
    );
  }

  Future<List<DriveBackupEntry>> listBackups({
    required String clientId,
    String clientSecret = '',
  }) async {
    final token = await _getValidAccessToken(
      clientId: clientId,
      clientSecret: clientSecret,
    );
    final folderId = await _ensureBackupFolderId(token);

    final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'q': "'$folderId' in parents and trashed = false",
      'orderBy': 'modifiedTime desc',
      'fields': 'files(id,name,modifiedTime,size)',
    });
    final res = await _http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) {
      throw GoogleDriveException('تعذر جلب قائمة النسخ من Drive: ${res.body}');
    }
    final files =
        (jsonDecode(res.body) as Map<String, dynamic>)['files'] as List<dynamic>;
    return files.map((raw) {
      final m = raw as Map<String, dynamic>;
      return DriveBackupEntry(
        id: m['id'] as String,
        name: m['name'] as String,
        modifiedTime: DateTime.tryParse((m['modifiedTime'] as String?) ?? ''),
        sizeBytes: int.tryParse((m['size'] as String?) ?? '') ?? 0,
      );
    }).toList();
  }

  Future<Uint8List> downloadBackup({
    required String fileId,
    required String clientId,
    String clientSecret = '',
  }) async {
    final token = await _getValidAccessToken(
      clientId: clientId,
      clientSecret: clientSecret,
    );
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files/$fileId', {
      'alt': 'media',
    });
    final res = await _http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) {
      throw GoogleDriveException('فشل تنزيل النسخة من Drive: ${res.body}');
    }
    return res.bodyBytes;
  }
}
