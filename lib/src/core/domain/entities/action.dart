class Action {
  final String id;
  final String description;
  final DateTime timestamp;
  final String impact;
  final Map<String, dynamic> metadata;

  Action({
    required this.id,
    required this.description,
    required this.timestamp,
    required this.impact,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'description': description,
    'timestamp': timestamp.toIso8601String(),
    'impact': impact,
    'metadata': metadata,
  };

  factory Action.fromJson(Map<String, dynamic> json) => Action(
    id: json['id'] as String,
    description: json['description'] as String,
    timestamp: DateTime.parse(json['timestamp'] as String),
    impact: json['impact'] as String,
    metadata: json['metadata'] as Map<String, dynamic>? ?? {},
  );

  @override
  String toString() => 'Action(id: $id, description: $description)';
}
