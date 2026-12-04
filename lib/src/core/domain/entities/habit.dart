class Habit {
  final String id;
  final String actionName;
  final int occurrenceCount;
  final DateTime firstDetected;
  final DateTime lastOccurrence;
  final String impact;
  final List<DateTime> occurrenceDates;

  Habit({
    required this.id,
    required this.actionName,
    required this.occurrenceCount,
    required this.firstDetected,
    required this.lastOccurrence,
    required this.impact,
    required this.occurrenceDates,
  });

  /// Check if habit is stale (inactive for threshold duration)
  bool isStale(Duration threshold) {
    return DateTime.now().difference(lastOccurrence) > threshold;
  }

  /// Get average frequency per day
  double get frequencyPerDay {
    if (occurrenceDates.isEmpty) return 0.0;
    final daySpan = lastOccurrence.difference(firstDetected).inDays;
    if (daySpan == 0) return occurrenceCount.toDouble();
    return occurrenceCount / (daySpan + 1);
  }

  /// Get statistics summary
  Map<String, dynamic> getStatistics() {
    final daySpan = lastOccurrence.difference(firstDetected).inDays;
    return {
      'totalOccurrences': occurrenceCount,
      'daySpan': daySpan,
      'averagePerDay': frequencyPerDay,
      'firstDetected': firstDetected.toIso8601String(),
      'lastOccurrence': lastOccurrence.toIso8601String(),
    };
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'actionName': actionName,
    'occurrenceCount': occurrenceCount,
    'firstDetected': firstDetected.toIso8601String(),
    'lastOccurrence': lastOccurrence.toIso8601String(),
    'impact': impact,
    'occurrenceDates': occurrenceDates.map((d) => d.toIso8601String()).toList(),
  };

  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
    id: json['id'] as String,
    actionName: json['actionName'] as String,
    occurrenceCount: json['occurrenceCount'] as int,
    firstDetected: DateTime.parse(json['firstDetected'] as String),
    lastOccurrence: DateTime.parse(json['lastOccurrence'] as String),
    impact: json['impact'] as String,
    occurrenceDates: (json['occurrenceDates'] as List<dynamic>)
        .map((d) => DateTime.parse(d as String))
        .toList(),
  );

  @override
  String toString() => 'Habit(id: $id, actionName: $actionName, count: $occurrenceCount)';
}
