import 'package:flutter_test/flutter_test.dart';
import 'package:personal_library/domain/models/library_filter.dart';
import 'package:personal_library/domain/models/watch_progress.dart';

void main() {
  group('WatchProgress', () {
    test('formats duration and calculates progress ratio accurately', () {
      final wp = WatchProgress(
        filePath: '/anime/ep01.mkv',
        itemId: 'anime_1',
        positionSeconds: 750,
        durationSeconds: 1500,
        isWatched: false,
        updatedAt: DateTime(2026, 11, 27),
      );

      expect(wp.progressRatio, 0.5);
      expect(wp.formattedPosition, '12:30');
      expect(wp.formattedDuration, '25:00');
    });

    test('serializes and deserializes via toMap / fromMap', () {
      final now = DateTime(2026, 11, 27, 10, 30);
      final wp = WatchProgress(
        filePath: '/anime/ep02.mkv',
        itemId: 'anime_1',
        positionSeconds: 120,
        durationSeconds: 1400,
        isWatched: true,
        updatedAt: now,
      );

      final restored = WatchProgress.fromMap(wp.toMap());
      expect(restored.filePath, wp.filePath);
      expect(restored.itemId, wp.itemId);
      expect(restored.positionSeconds, 120);
      expect(restored.durationSeconds, 1400);
      expect(restored.isWatched, isTrue);
    });
  });

  group('LibraryFilter', () {
    test('defaults to OR genre match mode and supports AND mode', () {
      const defaultFilter = LibraryFilter();
      expect(defaultFilter.genreMatchMode, GenreMatchMode.or);

      final andFilter = defaultFilter.copyWith(
        selectedGenres: {'Action', 'Fantasy'},
        genreMatchMode: GenreMatchMode.and,
      );
      expect(andFilter.genreMatchMode, GenreMatchMode.and);
      expect(andFilter.hasActiveFilters, isTrue);
    });
  });
}
