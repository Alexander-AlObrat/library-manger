import 'package:flutter/foundation.dart';

import '../../../../data/repositories/library_repository.dart';
import '../../../../domain/models/library_filter.dart';
import '../../../../domain/models/media_enums.dart';
import '../../../../domain/models/media_item.dart';

/// Holds independent list, search, filter, and sort state for Games and Anime.
class LibraryViewModel extends ChangeNotifier {
  LibraryViewModel({LibraryRepository? repository})
    : _repository = repository ?? LibraryRepository();

  final LibraryRepository _repository;

  List<LibraryItem> _games = const [];
  List<LibraryItem> get games => _games;

  List<LibraryItem> _anime = const [];
  List<LibraryItem> get anime => _anime;

  LibraryFilter _gamesFilter = const LibraryFilter();
  LibraryFilter get gamesFilter => _gamesFilter;

  LibraryFilter _animeFilter = const LibraryFilter();
  LibraryFilter get animeFilter => _animeFilter;

  bool _isLoadingGames = false;
  bool get isLoadingGames => _isLoadingGames;

  bool _isLoadingAnime = false;
  bool get isLoadingAnime => _isLoadingAnime;

  Future<void> loadAll({bool showSkeleton = true}) async {
    await Future.wait([
      loadGames(showSkeleton: showSkeleton),
      loadAnime(showSkeleton: showSkeleton),
    ]);
  }

  Future<void> loadGames({bool showSkeleton = true}) async {
    if (showSkeleton) {
      _isLoadingGames = true;
      notifyListeners();
    }
    try {
      _games = await _repository.getItems(
        type: MediaType.game,
        filter: _gamesFilter,
      );
    } finally {
      _isLoadingGames = false;
      notifyListeners();
    }
  }

  Future<void> loadAnime({bool showSkeleton = true}) async {
    if (showSkeleton) {
      _isLoadingAnime = true;
      notifyListeners();
    }
    try {
      _anime = await _repository.getItems(
        type: MediaType.anime,
        filter: _animeFilter,
      );
    } finally {
      _isLoadingAnime = false;
      notifyListeners();
    }
  }

  LibraryFilter filterFor(MediaType type) =>
      type == MediaType.game ? _gamesFilter : _animeFilter;

  List<LibraryItem> itemsFor(MediaType type) =>
      type == MediaType.game ? _games : _anime;

  bool isLoadingFor(MediaType type) =>
      type == MediaType.game ? _isLoadingGames : _isLoadingAnime;

  Future<void> updateFilter(MediaType type, LibraryFilter filter) async {
    if (type == MediaType.game) {
      _gamesFilter = filter;
      await loadGames(showSkeleton: false);
    } else {
      _animeFilter = filter;
      await loadAnime(showSkeleton: false);
    }
  }

  Future<void> resetFilter(MediaType type) async {
    await updateFilter(type, const LibraryFilter());
  }

  Future<void> deleteItem(LibraryItem item) async {
    await _repository.deleteItem(item.id);
    if (item.type == MediaType.game) {
      await loadGames(showSkeleton: false);
    } else {
      await loadAnime(showSkeleton: false);
    }
  }
}
