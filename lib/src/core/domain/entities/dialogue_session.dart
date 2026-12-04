import 'dialogue_message.dart';
import 'redaction_map.dart';

class DialogueSession {
  final String id;
  final List<DialogueMessage> messages;
  final DateTime createdAt;
  final List<RedactionMap> redactionMaps;
  final String? title;

  DialogueSession({
    required this.id,
    required this.messages,
    required this.createdAt,
    required this.redactionMaps,
    this.title,
  });

  /// Generate auto-title from first user message
  String get displayTitle {
    if (title != null && title!.isNotEmpty) return title!;
    
    final firstUserMsg = messages.firstWhere(
      (m) => m.role == 'user',
      orElse: () => DialogueMessage(
        id: 'default',
        role: 'user',
        content: 'Dialogue',
        timestamp: DateTime.now(),
      ),
    );
    
    return firstUserMsg.content.length > 50
        ? '${firstUserMsg.content.substring(0, 47)}...'
        : firstUserMsg.content;
  }

  /// Get session duration
  Duration get duration {
    if (messages.isEmpty) return Duration.zero;
    final firstTime = messages.first.timestamp;
    final lastTime = messages.last.timestamp;
    return lastTime.difference(firstTime);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'messages': messages.map((m) => m.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'redactionMaps': redactionMaps.map((r) => r.toJson()).toList(),
    'title': title,
  };

  factory DialogueSession.fromJson(Map<String, dynamic> json) => DialogueSession(
    id: json['id'] as String,
    messages: (json['messages'] as List<dynamic>)
        .map((m) => DialogueMessage.fromJson(m as Map<String, dynamic>))
        .toList(),
    createdAt: DateTime.parse(json['createdAt'] as String),
    redactionMaps: (json['redactionMaps'] as List<dynamic>)
        .map((r) => RedactionMap.fromJson(r as Map<String, dynamic>))
        .toList(),
    title: json['title'] as String?,
  );
}
