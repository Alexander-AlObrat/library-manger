/// Represents a video episode file discovered in an anime part folder.
class EpisodeFile {
  const EpisodeFile({
    required this.title,
    required this.filePath,
    required this.episodeNumber,
    required this.sizeBytes,
  });

  final String title;
  final String filePath;
  final int? episodeNumber;
  final int sizeBytes;

  String get formattedSize {
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(0)} KB';
    }
    if (sizeBytes < 1024 * 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(sizeBytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
