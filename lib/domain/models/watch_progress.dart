/// Tracks watch progress and completion status for an anime episode file.
class WatchProgress {
  const WatchProgress({
    required this.filePath,
    required this.itemId,
    this.positionSeconds = 0,
    this.durationSeconds = 0,
    this.isWatched = false,
    required this.updatedAt,
  });

  final String filePath;
  final String itemId;
  final int positionSeconds;
  final int durationSeconds;
  final bool isWatched;
  final DateTime updatedAt;

  double get progressRatio {
    if (durationSeconds <= 0) return isWatched ? 1.0 : 0.0;
    return (positionSeconds / durationSeconds).clamp(0.0, 1.0);
  }

  String get formattedPosition => _formatDuration(positionSeconds);
  String get formattedDuration => _formatDuration(durationSeconds);

  static String _formatDuration(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final hours = safe ~/ 3600;
    final minutes = (safe % 3600) ~/ 60;
    final seconds = safe % 60;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toMap() {
    return {
      'file_path': filePath,
      'item_id': itemId,
      'position_seconds': positionSeconds,
      'duration_seconds': durationSeconds,
      'is_watched': isWatched ? 1 : 0,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory WatchProgress.fromMap(Map<String, dynamic> map) {
    return WatchProgress(
      filePath: map['file_path'] as String,
      itemId: map['item_id'] as String,
      positionSeconds: (map['position_seconds'] as num?)?.toInt() ?? 0,
      durationSeconds: (map['duration_seconds'] as num?)?.toInt() ?? 0,
      isWatched: (map['is_watched'] as num?)?.toInt() == 1,
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  WatchProgress copyWith({
    int? positionSeconds,
    int? durationSeconds,
    bool? isWatched,
    DateTime? updatedAt,
  }) {
    return WatchProgress(
      filePath: filePath,
      itemId: itemId,
      positionSeconds: positionSeconds ?? this.positionSeconds,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      isWatched: isWatched ?? this.isWatched,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
