/// Sort criteria for displaying Games or Anime lists.
enum LibrarySortBy {
  updatedAt,
  createdAt,
  title,
  rating,
}

/// How multiple selected genres are matched against an item.
enum GenreMatchMode {
  or,
  and,
}

/// Filter & sort state shared independently per Games / Anime page.
class LibraryFilter {
  const LibraryFilter({
    this.searchQuery = '',
    this.selectedGenres = const {},
    this.genreMatchMode = GenreMatchMode.or,
    this.minRating = 0.0,
    this.adultFilter = AdultFilterMode.all,
    this.sortBy = LibrarySortBy.updatedAt,
    this.ascending = false,
  });

  final String searchQuery;
  final Set<String> selectedGenres;
  final GenreMatchMode genreMatchMode;
  final double minRating;
  final AdultFilterMode adultFilter;
  final LibrarySortBy sortBy;
  final bool ascending;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      selectedGenres.isNotEmpty ||
      minRating > 0.0 ||
      adultFilter != AdultFilterMode.all;

  LibraryFilter copyWith({
    String? searchQuery,
    Set<String>? selectedGenres,
    GenreMatchMode? genreMatchMode,
    double? minRating,
    AdultFilterMode? adultFilter,
    LibrarySortBy? sortBy,
    bool? ascending,
  }) {
    return LibraryFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedGenres: selectedGenres ?? this.selectedGenres,
      genreMatchMode: genreMatchMode ?? this.genreMatchMode,
      minRating: minRating ?? this.minRating,
      adultFilter: adultFilter ?? this.adultFilter,
      sortBy: sortBy ?? this.sortBy,
      ascending: ascending ?? this.ascending,
    );
  }
}

enum AdultFilterMode {
  all,
  excludeAdult,
  onlyAdult,
}
