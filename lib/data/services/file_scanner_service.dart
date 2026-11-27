import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/episode_file.dart';

/// Handles local file/folder scanning, media asset copying, and external launching.
class FileScannerService {
  FileScannerService._();
  static final FileScannerService instance = FileScannerService._();

  static const Set<String> _videoExtensions = {
    '.mp4',
    '.mkv',
    '.avi',
    '.webm',
    '.mov',
    '.m4v',
    '.flv',
    '.wmv',
    '.ts',
  };

  static final RegExp _episodeRegex = RegExp(
    r'(?:e|ep|episode|الحلقة)\s*0*(\d+)|\b(\d{1,4})\b',
    caseSensitive: false,
  );

  /// Converts a picked directory [Uri] (file:// on Windows, content:// on Android)
  /// to a filesystem path when possible.
  String resolveDirectoryUri(Uri uri) {
    if (uri.scheme == 'file') {
      return uri.toFilePath();
    }
    final decoded = Uri.decodeFull(uri.toString());
    final primaryMatch = RegExp(r'tree/primary:(.+)$').firstMatch(decoded);
    if (primaryMatch != null) {
      return '/storage/emulated/0/${primaryMatch.group(1)}';
    }
    if (decoded.endsWith('tree/primary:')) {
      return '/storage/emulated/0';
    }
    return uri.toString();
  }

  /// Copies an image (cover or screenshot) into app-managed storage so it persists safely.
  Future<String> importImageToLibrary(
    String sourcePath, {
    required String subfolder,
  }) async {
    final supportDir = await getApplicationSupportDirectory();
    final targetDir = Directory(p.join(supportDir.path, 'media', subfolder));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final destPath = p.join(targetDir.path, '${const Uuid().v4()}$ext');
    await File(sourcePath).copy(destPath);
    return destPath;
  }

  /// Scans [folderPath] for video episodes and returns them ordered naturally.
  Future<List<EpisodeFile>> scanAnimeEpisodes(String folderPath) async {
    final dir = Directory(folderPath);
    if (!await dir.exists()) return const [];

    final episodes = <EpisodeFile>[];
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File) {
        final ext = p.extension(entity.path).toLowerCase();
        if (_videoExtensions.contains(ext)) {
          final name = p.basenameWithoutExtension(entity.path);
          final stat = await entity.stat();
          episodes.add(
            EpisodeFile(
              title: name,
              filePath: entity.path,
              episodeNumber: _extractEpisodeNumber(name),
              sizeBytes: stat.size,
            ),
          );
        }
      }
    }

    episodes.sort((a, b) {
      if (a.episodeNumber != null && b.episodeNumber != null) {
        final cmp = a.episodeNumber!.compareTo(b.episodeNumber!);
        if (cmp != 0) return cmp;
      }
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });

    return episodes;
  }

  int? _extractEpisodeNumber(String filename) {
    final matches = _episodeRegex.allMatches(filename).toList();
    for (final match in matches) {
      final g1 = match.group(1);
      if (g1 != null) return int.tryParse(g1);
    }
    for (final match in matches) {
      final g2 = match.group(2);
      if (g2 != null) {
        final val = int.tryParse(g2);
        // Avoid misreading resolution numbers like 1080 or 720 as episode numbers.
        if (val != null && val != 1080 && val != 720 && val != 480 && val != 2160) {
          return val;
        }
      }
    }
    return null;
  }

  /// Opens the linked file or folder in the OS explorer / launcher.
  Future<({bool ok, String message})> openLinkedPath(String targetPath) async {
    final existsAsFile = await File(targetPath).exists();
    final existsAsDir = await Directory(targetPath).exists();
    if (!existsAsFile && !existsAsDir) {
      return (ok: false, message: 'المسار غير موجود: $targetPath');
    }

    if (Platform.isWindows) {
      if (existsAsDir) {
        await Process.start('explorer.exe', [targetPath], mode: ProcessStartMode.detached);
        return (ok: true, message: 'تم فتح المجلد');
      } else {
        final res = await OpenFilex.open(targetPath);
        if (res.type == ResultType.done) {
          return (ok: true, message: 'تم فتح الملف');
        }
        await Process.start(
          'explorer.exe',
          ['/select,', targetPath],
          mode: ProcessStartMode.detached,
        );
        return (ok: true, message: 'تم تحديد الملف في المستكشف');
      }
    }

    final result = await OpenFilex.open(targetPath);
    return (
      ok: result.type == ResultType.done,
      message: result.type == ResultType.done
          ? 'تم فتح المسار'
          : 'تعذر فتح المسار: ${result.message}',
    );
  }

  /// Opens a video file using either a custom player binary or OS default chooser.
  Future<({bool ok, String message})> openVideoExternally(
    String videoPath, {
    String? customPlayerPath,
  }) async {
    if (!await File(videoPath).exists()) {
      return (ok: false, message: 'ملف الفيديو غير موجود');
    }

    if (Platform.isWindows &&
        customPlayerPath != null &&
        customPlayerPath.trim().isNotEmpty) {
      if (!await File(customPlayerPath).exists()) {
        return (ok: false, message: 'ملف المشغل المخصص غير موجود');
      }
      await Process.start(
        customPlayerPath,
        [videoPath],
        mode: ProcessStartMode.detached,
      );
      return (ok: true, message: 'تم التشغيل عبر المشغل المخصص');
    }

    final result = await OpenFilex.open(videoPath, type: 'video/*');
    return (
      ok: result.type == ResultType.done,
      message: result.type == ResultType.done
          ? 'تم فتح المشغل الخارجي'
          : 'تعذر فتح المشغل الخارجي: ${result.message}',
    );
  }

  static const List<String> _ignoredExeKeywords = [
    'unins',
    'uninstall',
    'setup',
    'redist',
    'vcredist',
    'dxsetup',
    'crashhandler',
    'unitycrashhandler',
    'ue4prereq',
    'ueprereq',
    'dotnet',
    'updater',
    'crashreport',
  ];

  /// Detects a playable `.exe` file from [linkedPath] (either direct `.exe` file
  /// or inside the game folder on Windows). Returns `null` if none found.
  Future<String?> detectGameExecutable(
    String? linkedPath, {
    String? itemTitle,
  }) async {
    if (!Platform.isWindows || linkedPath == null || linkedPath.trim().isEmpty) {
      return null;
    }

    final file = File(linkedPath);
    if (await file.exists()) {
      return p.extension(linkedPath).toLowerCase() == '.exe' ? linkedPath : null;
    }

    final dir = Directory(linkedPath);
    if (!await dir.exists()) return null;

    final candidates = <File>[];
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File && p.extension(entity.path).toLowerCase() == '.exe') {
        final lowerName = p.basenameWithoutExtension(entity.path).toLowerCase();
        final isIgnored = _ignoredExeKeywords.any(lowerName.contains);
        if (!isIgnored) {
          candidates.add(entity);
        }
      }
    }

    if (candidates.isEmpty) return null;

    // Prefer an exe whose name shares words with itemTitle.
    if (itemTitle != null && itemTitle.trim().isNotEmpty) {
      final tokens = itemTitle
          .toLowerCase()
          .split(RegExp(r'[^a-z0-9\u0600-\u06FF]+'))
          .where((t) => t.length >= 2)
          .toList();
      for (final candidate in candidates) {
        final name = p.basenameWithoutExtension(candidate.path).toLowerCase();
        if (tokens.any(name.contains)) {
          return candidate.path;
        }
      }
    }

    // Otherwise prefer the largest executable (usually the main game binary).
    File best = candidates.first;
    var bestSize = (await best.stat()).size;
    for (final candidate in candidates.skip(1)) {
      final size = (await candidate.stat()).size;
      if (size > bestSize) {
        best = candidate;
        bestSize = size;
      }
    }
    return best.path;
  }

  /// Launches a detected game `.exe` directly with its parent folder as working directory.
  Future<({bool ok, String message})> launchGameExecutable(String exePath) async {
    if (!await File(exePath).exists()) {
      return (ok: false, message: 'ملف اللعبة غير موجود: $exePath');
    }
    await Process.start(
      exePath,
      const [],
      workingDirectory: p.dirname(exePath),
      mode: ProcessStartMode.detached,
    );
    return (ok: true, message: 'تم تشغيل اللعبة: ${p.basename(exePath)}');
  }
}
