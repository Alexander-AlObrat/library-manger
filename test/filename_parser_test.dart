import 'package:flutter_test/flutter_test.dart';
import 'package:personal_library/domain/models/media_enums.dart';
import 'package:personal_library/domain/utils/filename_parser.dart';

void main() {
  group('FilenameParser.parseGamePath', () {
    test('extracts title and version from dotted game filename', () {
      final parsed = FilenameParser.parseGamePath(
        r'C:\Games\Elden.Ring.v1.12.1.[FitGirl].exe',
      );
      expect(parsed.title, 'Elden Ring');
      expect(parsed.version, 'v1.12.1');
    });

    test('extracts title and build version from folder path', () {
      final parsed = FilenameParser.parseGamePath(
        r'D:\Library\Hades_II_Build_99123',
      );
      expect(parsed.title, 'Hades II');
      expect(parsed.version, 'Build_99123');
    });
  });

  group('FilenameParser.parseAnimePath', () {
    test('extracts anime title, part number, season, and year', () {
      final parsed = FilenameParser.parseAnimePath(
        r'D:\Anime\Solo Leveling Season 2 Winter 2026 [1080p]',
      );
      expect(parsed.title, 'Solo Leveling');
      expect(parsed.partNumber, 2);
      expect(parsed.season, AnimeSeason.winter);
      expect(parsed.year, 2026);
    });

    test('handles Arabic season and part labels', () {
      final parsed = FilenameParser.parseAnimePath(
        r'/storage/emulated/0/Anime/هجوم العمالقة الجزء الثالث خريف 2025',
      );
      expect(parsed.title, 'هجوم العمالقة');
      expect(parsed.partNumber, 3);
      expect(parsed.season, AnimeSeason.fall);
      expect(parsed.year, 2025);
    });
  });
}
