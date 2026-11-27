import 'media_enums.dart';

/// Represents a part or season of an anime item.
class AnimePart {
  const AnimePart({
    required this.id,
    required this.itemId,
    required this.partTitle,
    required this.partNumber,
    required this.season,
    required this.year,
    this.folderPath,
  });

  final String id;
  final String itemId;
  final String partTitle;
  final int partNumber;
  final AnimeSeason season;
  final int year;
  final String? folderPath;

  String get seasonYearLabel => '${season.arabicLabel} $year';

  AnimePart copyWith({
    String? id,
    String? itemId,
    String? partTitle,
    int? partNumber,
    AnimeSeason? season,
    int? year,
    String? folderPath,
  }) {
    return AnimePart(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      partTitle: partTitle ?? this.partTitle,
      partNumber: partNumber ?? this.partNumber,
      season: season ?? this.season,
      year: year ?? this.year,
      folderPath: folderPath ?? this.folderPath,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'item_id': itemId,
      'part_title': partTitle,
      'part_number': partNumber,
      'season': season.dbValue,
      'year': year,
      'folder_path': folderPath,
    };
  }

  factory AnimePart.fromMap(Map<String, dynamic> map) {
    return AnimePart(
      id: map['id'] as String,
      itemId: map['item_id'] as String,
      partTitle: map['part_title'] as String,
      partNumber: (map['part_number'] as num).toInt(),
      season: AnimeSeason.fromDb(map['season'] as String),
      year: (map['year'] as num).toInt(),
      folderPath: map['folder_path'] as String?,
    );
  }
}
