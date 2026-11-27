import 'dart:convert';

import 'anime_part.dart';
import 'game_version.dart';
import 'media_enums.dart';

/// Core domain model representing either a Game or an Anime ("العنصر").
class LibraryItem {
  const LibraryItem({
    required this.id,
    required this.type,
    required this.title,
    required this.synopsis,
    required this.comment,
    required this.rating,
    required this.genres,
    required this.createdAt,
    required this.updatedAt,
    this.filePath,
    this.coverPath,
    this.isAdult = false,
    this.gameVersions = const [],
    this.animeParts = const [],
    this.galleryPaths = const [],
  });

  final String id;
  final MediaType type;
  final String title;
  final String synopsis;
  final String comment;
  final double rating; // 0.0 to 10.0
  final List<String> genres;
  final String? filePath;
  final String? coverPath;
  final bool isAdult;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<GameVersion> gameVersions;
  final List<AnimePart> animeParts;
  final List<String> galleryPaths;

  LibraryItem copyWith({
    String? id,
    MediaType? type,
    String? title,
    String? synopsis,
    String? comment,
    double? rating,
    List<String>? genres,
    String? filePath,
    String? coverPath,
    bool? isAdult,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<GameVersion>? gameVersions,
    List<AnimePart>? animeParts,
    List<String>? galleryPaths,
  }) {
    return LibraryItem(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      synopsis: synopsis ?? this.synopsis,
      comment: comment ?? this.comment,
      rating: rating ?? this.rating,
      genres: genres ?? this.genres,
      filePath: filePath ?? this.filePath,
      coverPath: coverPath ?? this.coverPath,
      isAdult: isAdult ?? this.isAdult,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      gameVersions: gameVersions ?? this.gameVersions,
      animeParts: animeParts ?? this.animeParts,
      galleryPaths: galleryPaths ?? this.galleryPaths,
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'id': id,
      'type': type.dbValue,
      'title': title,
      'synopsis': synopsis,
      'comment': comment,
      'rating': rating,
      'genres_json': jsonEncode(genres),
      'file_path': filePath,
      'cover_path': coverPath,
      'is_adult': isAdult ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory LibraryItem.fromDbMap(
    Map<String, dynamic> map, {
    List<GameVersion> gameVersions = const [],
    List<AnimePart> animeParts = const [],
    List<String> galleryPaths = const [],
  }) {
    final rawGenres = jsonDecode((map['genres_json'] as String?) ?? '[]') as List;
    return LibraryItem(
      id: map['id'] as String,
      type: MediaType.fromDb(map['type'] as String),
      title: map['title'] as String,
      synopsis: (map['synopsis'] as String?) ?? '',
      comment: (map['comment'] as String?) ?? '',
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      genres: rawGenres.map((e) => e.toString()).toList(),
      filePath: map['file_path'] as String?,
      coverPath: map['cover_path'] as String?,
      isAdult: (map['is_adult'] as int? ?? 0) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      gameVersions: gameVersions,
      animeParts: animeParts,
      galleryPaths: galleryPaths,
    );
  }

  Map<String, dynamic> toBackupJson() {
    return {
      ...toDbMap(),
      'game_versions': gameVersions.map((v) => v.toMap()).toList(),
      'anime_parts': animeParts.map((p) => p.toMap()).toList(),
      'gallery_paths': galleryPaths,
    };
  }
}
