/// Genre/category definition with Arabic display label and adult flag.
class GenreOption {
  const GenreOption({
    required this.id,
    required this.arabicLabel,
    required this.englishLabel,
    this.isAdult = false,
  });

  final String id;
  final String arabicLabel;
  final String englishLabel;
  final bool isAdult;

  String get displayLabel => '$arabicLabel ($englishLabel)';
}

class LibraryGenres {
  LibraryGenres._();

  static const List<GenreOption> standardGenres = [
    GenreOption(id: 'Action', arabicLabel: 'أكشن', englishLabel: 'Action'),
    GenreOption(id: 'Adventure', arabicLabel: 'مغامرات', englishLabel: 'Adventure'),
    GenreOption(id: 'Horror', arabicLabel: 'رعب', englishLabel: 'Horror'),
    GenreOption(id: 'RPG', arabicLabel: 'تقمص أدوار', englishLabel: 'RPG'),
    GenreOption(id: 'Fantasy', arabicLabel: 'فانتازيا', englishLabel: 'Fantasy'),
    GenreOption(id: 'Sci-Fi', arabicLabel: 'خيال علمي', englishLabel: 'Sci-Fi'),
    GenreOption(id: 'Drama', arabicLabel: 'دراما', englishLabel: 'Drama'),
    GenreOption(id: 'Comedy', arabicLabel: 'كوميديا', englishLabel: 'Comedy'),
    GenreOption(id: 'Romance', arabicLabel: 'رومانسي', englishLabel: 'Romance'),
    GenreOption(id: 'Mystery', arabicLabel: 'غموض', englishLabel: 'Mystery'),
    GenreOption(id: 'Thriller', arabicLabel: 'إثارة', englishLabel: 'Thriller'),
    GenreOption(id: 'Strategy', arabicLabel: 'استراتيجية', englishLabel: 'Strategy'),
    GenreOption(id: 'Simulation', arabicLabel: 'محاكاة', englishLabel: 'Simulation'),
    GenreOption(id: 'Sports', arabicLabel: 'رياضة', englishLabel: 'Sports'),
    GenreOption(id: 'Slice of Life', arabicLabel: 'شريحة من الحياة', englishLabel: 'Slice of Life'),
    GenreOption(id: 'Isekai', arabicLabel: 'إيسيكاي', englishLabel: 'Isekai'),
    GenreOption(id: 'Mecha', arabicLabel: 'ميكا', englishLabel: 'Mecha'),
    GenreOption(id: 'Shonen', arabicLabel: 'شونين', englishLabel: 'Shonen'),
    GenreOption(id: 'Seinen', arabicLabel: 'سينين', englishLabel: 'Seinen'),
    GenreOption(id: 'Survival', arabicLabel: 'بقاء', englishLabel: 'Survival'),
  ];

  static const List<GenreOption> adultGenres = [
    GenreOption(id: '18+', arabicLabel: 'للبالغين +18', englishLabel: '18+', isAdult: true),
    GenreOption(id: 'Mature', arabicLabel: 'ناضج', englishLabel: 'Mature', isAdult: true),
    GenreOption(id: 'Gore', arabicLabel: 'دموي / عنيف', englishLabel: 'Gore', isAdult: true),
    GenreOption(id: 'Ecchi', arabicLabel: 'إيتشي', englishLabel: 'Ecchi', isAdult: true),
    GenreOption(id: 'Psychological 18+', arabicLabel: 'نفسي للبالغين', englishLabel: 'Psychological 18+', isAdult: true),
  ];

  static const List<GenreOption> all = [...standardGenres, ...adultGenres];

  static bool isAdultGenre(String genreId) {
    return adultGenres.any((g) => g.id.toLowerCase() == genreId.toLowerCase());
  }

  static String labelFor(String genreId, {String languageCode = 'ar'}) {
    for (final g in all) {
      if (g.id.toLowerCase() == genreId.toLowerCase()) {
        return languageCode == 'en' ? g.englishLabel : g.arabicLabel;
      }
    }
    return genreId;
  }
}
