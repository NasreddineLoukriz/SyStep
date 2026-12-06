/// Encrypted local provenance for an accepted [ExtractedAction].
///
/// The adapter writes this representation under a versioned encrypted-storage
/// key. The reflection timestamp describes when the reflection was recorded,
/// not when the action was extracted or accepted.
class ActionRecord {
  const ActionRecord({
    required this.id,
    required this.reflectionId,
    required this.description,
    required this.normalizedDescription,
    required this.reflectedAt,
  });

  final String id;
  final String reflectionId;
  final String description;
  final String normalizedDescription;
  final DateTime reflectedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'reflectionId': reflectionId,
    'description': description,
    'normalizedDescription': normalizedDescription,
    'reflectedAt': reflectedAt.toIso8601String(),
  };

  factory ActionRecord.fromJson(Map<String, dynamic> json) => ActionRecord(
    id: json['id'] as String,
    reflectionId: json['reflectionId'] as String,
    description: json['description'] as String,
    normalizedDescription: json['normalizedDescription'] as String,
    reflectedAt: DateTime.parse(json['reflectedAt'] as String),
  );
}
