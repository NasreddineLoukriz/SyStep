class DialogueMessage {
  final String id;
  final String role; // 'user' or 'assistant'
  final String content;
  final DateTime timestamp;
  final String? redactedContent;
  final Map<String, dynamic>? metadata; // For storing detected actions, source, etc.

  DialogueMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.redactedContent,
    this.metadata,
  });

  bool get isUser => role == 'user';
  bool get isAssistant => role == 'assistant';

  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
    'redactedContent': redactedContent,
    'metadata': metadata,
  };

  factory DialogueMessage.fromJson(Map<String, dynamic> json) => DialogueMessage(
    id: json['id'] as String,
    role: json['role'] as String,
    content: json['content'] as String,
    timestamp: DateTime.parse(json['timestamp'] as String),
    redactedContent: json['redactedContent'] as String?,
    metadata: json['metadata'] as Map<String, dynamic>?,
  );

  @override
  String toString() => 'DialogueMessage(id: $id, role: $role, content: ${content.substring(0, 50)}...)';
}
