/// Encrypted local state that suppresses a qualifying [GentlePattern].
///
/// Hiding an observation preserves the underlying accepted action history.
class HiddenPatternState {
  const HiddenPatternState({required this.patternId, required this.hiddenAt});

  final String patternId;
  final DateTime hiddenAt;

  Map<String, dynamic> toJson() => {
    'patternId': patternId,
    'hiddenAt': hiddenAt.toIso8601String(),
  };

  factory HiddenPatternState.fromJson(Map<String, dynamic> json) =>
      HiddenPatternState(
        patternId: json['patternId'] as String,
        hiddenAt: DateTime.parse(json['hiddenAt'] as String),
      );
}
