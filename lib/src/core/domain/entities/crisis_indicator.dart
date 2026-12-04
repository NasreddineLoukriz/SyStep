class CrisisIndicator {
  final String id;
  final String detectedText;
  final List<String> matchedKeywords;
  final double severity; // 0.0 to 1.0
  final DateTime detectedAt;

  CrisisIndicator({
    required this.id,
    required this.detectedText,
    required this.matchedKeywords,
    required this.severity,
    required this.detectedAt,
  });

  bool get isHighSeverity => severity > 0.7;
  bool get isModerateSeverity => severity > 0.4 && severity <= 0.7;
  bool get isLowSeverity => severity <= 0.4;

  Map<String, dynamic> toJson() => {
    'id': id,
    'detectedText': detectedText,
    'matchedKeywords': matchedKeywords,
    'severity': severity,
    'detectedAt': detectedAt.toIso8601String(),
  };

  factory CrisisIndicator.fromJson(Map<String, dynamic> json) => CrisisIndicator(
    id: json['id'] as String,
    detectedText: json['detectedText'] as String,
    matchedKeywords: List<String>.from(json['matchedKeywords'] as List),
    severity: json['severity'] as double,
    detectedAt: DateTime.parse(json['detectedAt'] as String),
  );

  @override
  String toString() => 'CrisisIndicator(severity: $severity, keywords: ${matchedKeywords.length})';
}
