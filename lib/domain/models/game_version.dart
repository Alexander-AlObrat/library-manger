/// Represents a specific version release of a game item.
class GameVersion {
  const GameVersion({
    required this.id,
    required this.itemId,
    required this.versionLabel,
    required this.updateDate,
    this.filePath,
    this.notes = '',
  });

  final String id;
  final String itemId;
  final String versionLabel;
  final DateTime updateDate;
  final String? filePath;
  final String notes;

  GameVersion copyWith({
    String? id,
    String? itemId,
    String? versionLabel,
    DateTime? updateDate,
    String? filePath,
    String? notes,
  }) {
    return GameVersion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      versionLabel: versionLabel ?? this.versionLabel,
      updateDate: updateDate ?? this.updateDate,
      filePath: filePath ?? this.filePath,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'item_id': itemId,
      'version_label': versionLabel,
      'update_date': updateDate.toIso8601String(),
      'file_path': filePath,
      'notes': notes,
    };
  }

  factory GameVersion.fromMap(Map<String, dynamic> map) {
    return GameVersion(
      id: map['id'] as String,
      itemId: map['item_id'] as String,
      versionLabel: map['version_label'] as String,
      updateDate: DateTime.parse(map['update_date'] as String),
      filePath: map['file_path'] as String?,
      notes: (map['notes'] as String?) ?? '',
    );
  }
}
