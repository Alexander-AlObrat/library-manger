/// Represents the type of media item stored in the personal library.
enum MediaType {
  game,
  anime;

  String get dbValue => name;

  static MediaType fromDb(String value) {
    return MediaType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MediaType.game,
    );
  }
}

/// Anime broadcast season options.
enum AnimeSeason {
  winter,
  spring,
  summer,
  fall;

  String get dbValue => name;

  String get arabicLabel => switch (this) {
    AnimeSeason.winter => 'شتاء',
    AnimeSeason.spring => 'ربيع',
    AnimeSeason.summer => 'صيف',
    AnimeSeason.fall => 'خريف',
  };

  String get englishLabel => switch (this) {
    AnimeSeason.winter => 'Winter',
    AnimeSeason.spring => 'Spring',
    AnimeSeason.summer => 'Summer',
    AnimeSeason.fall => 'Fall',
  };

  static AnimeSeason fromDb(String value) {
    return AnimeSeason.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AnimeSeason.winter,
    );
  }
}
