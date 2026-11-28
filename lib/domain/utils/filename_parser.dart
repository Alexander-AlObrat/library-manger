import 'package:path/path.dart' as p;

import '../models/media_enums.dart';

/// Parsed metadata extracted from a game file/folder or anime folder name.
class ParsedMediaMetadata {
  const ParsedMediaMetadata({
    required this.title,
    this.version,
    this.partNumber,
    this.partTitle,
    this.season,
    this.year,
  });

  final String title;
  final String? version;
  final int? partNumber;
  final String? partTitle;
  final AnimeSeason? season;
  final int? year;
}

/// Extracts clean titles, versions, seasons, and part numbers from paths.
class FilenameParser {
  FilenameParser._();

  static final RegExp _gameVersionRegex = RegExp(
    r'(?:^|[\s._\-\(\[])(v\d+(?:\.\d+)*(?:[a-zA-Z0-9\-_]*)?|ver\.?\s*\d+(?:\.\d+)*|build[\s._\-]?\d+|r\d+|patch[\s._\-]?\d+(?:\.\d+)*)(?:$|[\s._\-\)\]])',
    caseSensitive: false,
  );

  static final RegExp _releaseNoiseRegex = RegExp(
    r'[\(\[](?:repack|fitgirl|dodi|gog|codex|rune|elamigos|portable|win64|x64|x86|pc|apk|android|bd|bluray|1080p|720p|480p|hevc|x265|x264|10bit|aac|multi\d*)[^\)\]]*[\)\]]',
    caseSensitive: false,
  );

  static final RegExp _animeSeasonPartRegex = RegExp(
    r'(?:\b(?:season|part|cour|s)\s*0*(\d+)|\b(\d+)(?:st|nd|rd|th)\s+season|الجزء\s*(?:ال)?(\d+|الأول|الاول|الثاني|الثالث|الرابع|الخامس|السادس))',
    caseSensitive: false,
  );

  static final RegExp _yearRegex = RegExp(r'\b(19\d{2}|20\d{2})\b');

  static final RegExp _seasonNameRegex = RegExp(
    r'\b(winter|spring|summer|fall|autumn)\b|(شتاء|ربيع|صيف|خريف)',
    caseSensitive: false,
  );

  // Normalize Windows separators so p.basename works on all platforms (e.g. Linux CI).
  static String _basename(String path) =>
      p.basename(path.replaceAll('\\', '/'));

  static String _basenameWithoutExtension(String path) =>
      p.basenameWithoutExtension(path.replaceAll('\\', '/'));

  /// Extracts game title and version from a file or directory path.
  static ParsedMediaMetadata parseGamePath(String path) {
    final baseName = _basenameWithoutExtension(path);
    var cleaned = baseName.replaceAll(_releaseNoiseRegex, ' ');

    String? detectedVersion;
    final versionMatch = _gameVersionRegex.firstMatch(cleaned);
    if (versionMatch != null) {
      detectedVersion = versionMatch.group(1)?.trim();
      cleaned = cleaned.replaceRange(
        versionMatch.start,
        versionMatch.end,
        ' ',
      );
    }

    // Remove trailing standalone release tags after version extraction.
    cleaned = cleaned
        .replaceAll(RegExp(r'[._]+'), ' ')
        .replaceAll(RegExp(r'\s*-\s*(?:setup|installer|launcher)$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();

    if (cleaned.isEmpty) {
      cleaned = baseName.replaceAll(RegExp(r'[._]+'), ' ').trim();
    }

    return ParsedMediaMetadata(
      title: _toReadableTitle(cleaned),
      version: detectedVersion,
    );
  }

  /// Extracts anime title, part number, season, and year from a folder path.
  static ParsedMediaMetadata parseAnimePath(String path) {
    final folderName = _basename(path);
    var cleaned = folderName.replaceAll(_releaseNoiseRegex, ' ');

    int? partNumber;
    final partMatch = _animeSeasonPartRegex.firstMatch(cleaned);
    if (partMatch != null) {
      final numericGroup = partMatch.group(1) ?? partMatch.group(2);
      if (numericGroup != null) {
        partNumber = int.tryParse(numericGroup);
      } else if (partMatch.group(3) != null) {
        partNumber = _arabicOrdinalToInt(partMatch.group(3)!);
      }
      cleaned = cleaned.replaceRange(partMatch.start, partMatch.end, ' ');
    }

    AnimeSeason? season;
    final seasonMatch = _seasonNameRegex.firstMatch(cleaned);
    if (seasonMatch != null) {
      final token = (seasonMatch.group(1) ?? seasonMatch.group(2) ?? '').toLowerCase();
      season = switch (token) {
        'winter' || 'شتاء' => AnimeSeason.winter,
        'spring' || 'ربيع' => AnimeSeason.spring,
        'summer' || 'صيف' => AnimeSeason.summer,
        'fall' || 'autumn' || 'خريف' => AnimeSeason.fall,
        _ => null,
      };
      cleaned = cleaned.replaceRange(seasonMatch.start, seasonMatch.end, ' ');
    }

    int? year;
    final yearMatch = _yearRegex.firstMatch(cleaned);
    if (yearMatch != null) {
      year = int.tryParse(yearMatch.group(1)!);
      cleaned = cleaned.replaceRange(yearMatch.start, yearMatch.end, ' ');
    }

    cleaned = cleaned
        .replaceAll(RegExp(r'[._]+'), ' ')
        .replaceAll(RegExp(r'[\(\)\[\]\-]+$'), '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();

    if (cleaned.isEmpty) {
      cleaned = folderName.replaceAll(RegExp(r'[._]+'), ' ').trim();
    }

    final resolvedPart = partNumber ?? 1;
    return ParsedMediaMetadata(
      title: _toReadableTitle(cleaned),
      partNumber: resolvedPart,
      partTitle: 'الجزء $resolvedPart',
      season: season ?? AnimeSeason.winter,
      year: year ?? DateTime.now().year,
    );
  }

  static int? _arabicOrdinalToInt(String word) {
    return switch (word) {
      'الأول' || 'الاول' => 1,
      'الثاني' => 2,
      'الثالث' => 3,
      'الرابع' => 4,
      'الخامس' => 5,
      'السادس' => 6,
      _ => int.tryParse(word),
    };
  }

  static String _toReadableTitle(String raw) {
    // Preserve Arabic or mixed-case titles while tidying lowercase/dot-separated ASCII words.
    if (raw.contains(RegExp(r'[\u0600-\u06FF]'))) {
      return raw.trim();
    }
    return raw
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) {
          if (w.toUpperCase() == w && w.length <= 4) return w;
          return w[0].toUpperCase() + w.substring(1);
        })
        .join(' ');
  }
}
