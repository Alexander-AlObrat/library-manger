import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/anime_part.dart';
import '../../domain/models/game_version.dart';
import '../../domain/models/media_item.dart';
import '../repositories/library_repository.dart';
import 'crypto_service.dart';

/// Creates and restores encrypted `.vault` backup bundles containing all library
/// items, versions, anime parts, and embedded cover/gallery images.
class BackupService {
  BackupService({
    LibraryRepository? repository,
    CryptoService? cryptoService,
  }) : _repository = repository ?? LibraryRepository(),
       _crypto = cryptoService ?? CryptoService();

  final LibraryRepository _repository;
  final CryptoService _crypto;

  /// Exports the full library to an AES-256-GCM encrypted & gzipped `.vault` payload.
  Future<Uint8List> createEncryptedBackup(String password) async {
    final items = await _repository.getItems();
    final embeddedImages = <String, String>{};

    Future<String?> embedImage(String? filePath) async {
      if (filePath == null || filePath.isEmpty) return null;
      final file = File(filePath);
      if (!await file.exists()) return null;
      final key = p.basename(filePath);
      if (!embeddedImages.containsKey(key)) {
        final bytes = await file.readAsBytes();
        embeddedImages[key] = base64Encode(bytes);
      }
      return key;
    }

    final serializedItems = <Map<String, dynamic>>[];
    for (final item in items) {
      final coverKey = await embedImage(item.coverPath);
      final galleryKeys = <String>[];
      for (final gPath in item.galleryPaths) {
        final gKey = await embedImage(gPath);
        if (gKey != null) galleryKeys.add(gKey);
      }

      serializedItems.add({
        ...item.toBackupJson(),
        'cover_asset_key': coverKey,
        'gallery_asset_keys': galleryKeys,
      });
    }

    final bundle = <String, dynamic>{
      'schema': 'personal_library_backup_v1',
      'exportedAt': DateTime.now().toIso8601String(),
      'itemCount': serializedItems.length,
      'items': serializedItems,
      'assets': embeddedImages,
    };

    final jsonBytes = utf8.encode(jsonEncode(bundle));
    final compressed = Uint8List.fromList(gzip.encode(jsonBytes));
    return _crypto.encryptBytes(compressed, password);
  }

  /// Decrypts and restores a `.vault` backup payload, returning the restored item count.
  Future<int> restoreEncryptedBackup(
    Uint8List encryptedBytes,
    String password, {
    bool mergeWithExisting = false,
  }) async {
    final compressed = await _crypto.decryptBytes(encryptedBytes, password);
    final jsonBytes = gzip.decode(compressed);
    final bundle = jsonDecode(utf8.decode(jsonBytes)) as Map<String, dynamic>;

    if (bundle['schema'] != 'personal_library_backup_v1') {
      throw const CryptoException('صيغة النسخة الاحتياطية غير مدعومة');
    }

    final assets = (bundle['assets'] as Map<String, dynamic>? ?? {})
        .map((k, v) => MapEntry(k, v as String));

    final supportDir = await getApplicationSupportDirectory();
    final coversDir = Directory(p.join(supportDir.path, 'media', 'covers'));
    final galleryDir = Directory(p.join(supportDir.path, 'media', 'gallery'));
    await coversDir.create(recursive: true);
    await galleryDir.create(recursive: true);

    Future<String?> restoreAsset(String? assetKey, Directory targetDir) async {
      if (assetKey == null || !assets.containsKey(assetKey)) return null;
      final bytes = base64Decode(assets[assetKey]!);
      final ext = p.extension(assetKey).isEmpty ? '.jpg' : p.extension(assetKey);
      final outPath = p.join(targetDir.path, '${const Uuid().v4()}$ext');
      await File(outPath).writeAsBytes(bytes);
      return outPath;
    }

    final rawItems = (bundle['items'] as List<dynamic>? ?? []);
    final restoredItems = <LibraryItem>[];

    for (final raw in rawItems) {
      final map = raw as Map<String, dynamic>;
      final coverPath =
          await restoreAsset(map['cover_asset_key'] as String?, coversDir) ??
          (map['cover_path'] as String?);

      final galleryPaths = <String>[];
      final galleryKeys = (map['gallery_asset_keys'] as List<dynamic>? ?? []);
      for (final gKey in galleryKeys) {
        final restored = await restoreAsset(gKey.toString(), galleryDir);
        if (restored != null) galleryPaths.add(restored);
      }

      final versions = (map['game_versions'] as List<dynamic>? ?? [])
          .map((v) => GameVersion.fromMap(v as Map<String, dynamic>))
          .toList();
      final parts = (map['anime_parts'] as List<dynamic>? ?? [])
          .map((p) => AnimePart.fromMap(p as Map<String, dynamic>))
          .toList();

      restoredItems.add(
        LibraryItem.fromDbMap(
          map,
          gameVersions: versions,
          animeParts: parts,
          galleryPaths: galleryPaths.isNotEmpty
              ? galleryPaths
              : (map['gallery_paths'] as List<dynamic>? ?? [])
                  .map((e) => e.toString())
                  .toList(),
        ).copyWith(coverPath: coverPath),
      );
    }

    if (mergeWithExisting) {
      for (final item in restoredItems) {
        await _repository.saveItem(item);
      }
    } else {
      await _repository.replaceAllItems(restoredItems);
    }

    return restoredItems.length;
  }
}
