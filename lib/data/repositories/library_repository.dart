import 'package:sqflite/sqflite.dart';

import '../../domain/models/anime_part.dart';
import '../../domain/models/game_version.dart';
import '../../domain/models/library_filter.dart';
import '../../domain/models/media_enums.dart';
import '../../domain/models/media_item.dart';
import '../../domain/models/watch_progress.dart';
import '../services/database_service.dart';

/// Repository managing Games and Anime items in SQLite.
class LibraryRepository {
  LibraryRepository({DatabaseService? databaseService})
    : _databaseService = databaseService ?? DatabaseService.instance;

  final DatabaseService _databaseService;

  Future<Database> get _db => _databaseService.database;

  Future<List<LibraryItem>> getItems({
    MediaType? type,
    LibraryFilter? filter,
  }) async {
    final db = await _db;
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (type != null) {
      whereClauses.add('type = ?');
      whereArgs.add(type.dbValue);
    }

    final rows = await db.query(
      'items',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
    );

    final items = <LibraryItem>[];
    for (final row in rows) {
      final item = await _hydrateItem(db, row);
      if (filter == null || _matchesFilter(item, filter)) {
        items.add(item);
      }
    }

    if (filter != null) {
      _sortItems(items, filter.sortBy, filter.ascending);
    } else {
      items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }
    return items;
  }

  Future<LibraryItem?> getItemById(String id) async {
    final db = await _db;
    final rows = await db.query('items', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return _hydrateItem(db, rows.first);
  }

  Future<LibraryItem> _hydrateItem(
    Database db,
    Map<String, dynamic> row,
  ) async {
    final id = row['id'] as String;
    final versionRows = await db.query(
      'game_versions',
      where: 'item_id = ?',
      whereArgs: [id],
      orderBy: 'update_date DESC',
    );
    final partRows = await db.query(
      'anime_parts',
      where: 'item_id = ?',
      whereArgs: [id],
      orderBy: 'part_number ASC',
    );
    final galleryRows = await db.query(
      'game_gallery',
      where: 'item_id = ?',
      whereArgs: [id],
      orderBy: 'sort_order ASC',
    );

    return LibraryItem.fromDbMap(
      row,
      gameVersions: versionRows.map(GameVersion.fromMap).toList(),
      animeParts: partRows.map(AnimePart.fromMap).toList(),
      galleryPaths: galleryRows.map((g) => g['image_path'] as String).toList(),
    );
  }

  bool _matchesFilter(LibraryItem item, LibraryFilter filter) {
    if (filter.adultFilter == AdultFilterMode.excludeAdult && item.isAdult) {
      return false;
    }
    if (filter.adultFilter == AdultFilterMode.onlyAdult && !item.isAdult) {
      return false;
    }
    if (item.rating < filter.minRating) {
      return false;
    }
    if (filter.selectedGenres.isNotEmpty) {
      bool matchesGenre(String selected) => item.genres.any(
        (g) => g.toLowerCase() == selected.toLowerCase(),
      );
      final matched = filter.genreMatchMode == GenreMatchMode.and
          ? filter.selectedGenres.every(matchesGenre)
          : filter.selectedGenres.any(matchesGenre);
      if (!matched) return false;
    }

    final query = filter.searchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      final matchesTitle = item.title.toLowerCase().contains(query);
      final matchesGenre = item.genres.any(
        (g) => g.toLowerCase().contains(query),
      );
      final matchesSynopsis = item.synopsis.toLowerCase().contains(query);
      if (!matchesTitle && !matchesGenre && !matchesSynopsis) {
        return false;
      }
    }
    return true;
  }

  void _sortItems(
    List<LibraryItem> items,
    LibrarySortBy sortBy,
    bool ascending,
  ) {
    items.sort((a, b) {
      final cmp = switch (sortBy) {
        LibrarySortBy.title => a.title.toLowerCase().compareTo(
          b.title.toLowerCase(),
        ),
        LibrarySortBy.rating => a.rating.compareTo(b.rating),
        LibrarySortBy.createdAt => a.createdAt.compareTo(b.createdAt),
        LibrarySortBy.updatedAt => a.updatedAt.compareTo(b.updatedAt),
      };
      return ascending ? cmp : -cmp;
    });
  }

  Future<void> saveItem(LibraryItem item) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert(
        'items',
        item.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      await txn.delete(
        'game_versions',
        where: 'item_id = ?',
        whereArgs: [item.id],
      );
      for (final version in item.gameVersions) {
        await txn.insert('game_versions', version.toMap());
      }

      await txn.delete(
        'anime_parts',
        where: 'item_id = ?',
        whereArgs: [item.id],
      );
      for (final part in item.animeParts) {
        await txn.insert('anime_parts', part.toMap());
      }

      await txn.delete(
        'game_gallery',
        where: 'item_id = ?',
        whereArgs: [item.id],
      );
      for (var i = 0; i < item.galleryPaths.length; i++) {
        await txn.insert('game_gallery', {
          'id': '${item.id}_gal_$i',
          'item_id': item.id,
          'image_path': item.galleryPaths[i],
          'sort_order': i,
        });
      }
    });
  }

  Future<void> deleteItem(String id) async {
    final db = await _db;
    await db.delete('items', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replaceAllItems(List<LibraryItem> items) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('game_gallery');
      await txn.delete('anime_parts');
      await txn.delete('game_versions');
      await txn.delete('items');
      for (final item in items) {
        await txn.insert('items', item.toDbMap());
        for (final version in item.gameVersions) {
          await txn.insert('game_versions', version.toMap());
        }
        for (final part in item.animeParts) {
          await txn.insert('anime_parts', part.toMap());
        }
        for (var i = 0; i < item.galleryPaths.length; i++) {
          await txn.insert('game_gallery', {
            'id': '${item.id}_gal_$i',
            'item_id': item.id,
            'image_path': item.galleryPaths[i],
            'sort_order': i,
          });
        }
      }
    });
  }

  // --- Episode Watch Progress ---

  Future<Map<String, WatchProgress>> getWatchProgressForItem(
    String itemId,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'episode_progress',
      where: 'item_id = ?',
      whereArgs: [itemId],
    );
    final result = <String, WatchProgress>{};
    for (final row in rows) {
      final wp = WatchProgress.fromMap(row);
      result[wp.filePath] = wp;
    }
    return result;
  }

  Future<WatchProgress?> getWatchProgress(String filePath) async {
    final db = await _db;
    final rows = await db.query(
      'episode_progress',
      where: 'file_path = ?',
      whereArgs: [filePath],
    );
    if (rows.isEmpty) return null;
    return WatchProgress.fromMap(rows.first);
  }

  Future<void> saveWatchProgress(WatchProgress progress) async {
    final db = await _db;
    await db.insert(
      'episode_progress',
      progress.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> setEpisodeWatched({
    required String filePath,
    required String itemId,
    required bool isWatched,
  }) async {
    final existing = await getWatchProgress(filePath);
    final next = WatchProgress(
      filePath: filePath,
      itemId: itemId,
      positionSeconds: isWatched ? (existing?.durationSeconds ?? 0) : 0,
      durationSeconds: existing?.durationSeconds ?? 0,
      isWatched: isWatched,
      updatedAt: DateTime.now(),
    );
    await saveWatchProgress(next);
  }
}
