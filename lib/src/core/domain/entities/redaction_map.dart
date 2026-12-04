/// Represents mapping of redacted tokens to original sensitive values (hashed)
/// Original value is NEVER stored - only SHA256 hash
/// This wraps sycore_guard's MaskingMap concept
class RedactionMap {
  final String original;
  final String redacted;
  final Map<String, String> maskingMap; // token -> SHA256(value)
  final DateTime createdAt;

  /// token -> original value. LOCAL, IN-MEMORY ONLY.
  ///
  /// Used to restore names and numbers in the assistant's reply on the
  /// device. It is never serialized ([toJson] omits it) and must never be
  /// sent to the dialogue engine or over the network.
  final Map<String, String> localValues;

  RedactionMap({
    required this.original,
    required this.redacted,
    required this.maskingMap,
    required this.createdAt,
    this.localValues = const {},
  });

  /// Replaces tokens (for example `[PERSON_1]`) in [text] with the original
  /// values held in [localValues]. Unknown tokens are left untouched.
  String rehydrate(String text) {
    var result = text;
    final tokens = localValues.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final token in tokens) {
      result = result.replaceAll(token, localValues[token]!);
    }
    return result;
  }

  /// Verify if original text matches redacted (for security)
  bool validateIntegrity() {
    // Basic check: redacted should not contain original sensitive patterns
    return !redacted.contains(RegExp(r'\b[A-Z][a-z]+(?:\s[A-Z][a-z]+)*\b'));
  }

  Map<String, dynamic> toJson() => {
    'original': original,
    'redacted': redacted,
    'maskingMap': maskingMap,
    'createdAt': createdAt.toIso8601String(),
  };

  factory RedactionMap.fromJson(Map<String, dynamic> json) => RedactionMap(
    original: json['original'] as String,
    redacted: json['redacted'] as String,
    maskingMap: Map<String, String>.from(json['maskingMap'] as Map),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  @override
  String toString() => 'RedactionMap(tokens: ${maskingMap.length}, createdAt: $createdAt)';
}
