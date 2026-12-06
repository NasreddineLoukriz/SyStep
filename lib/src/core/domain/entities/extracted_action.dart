/// An action identified locally from an evening reflection for review.
///
/// Instances remain in memory until a person accepts them. [id] is stable for
/// the current review attempt and lets accepted actions be persisted
/// idempotently by the habit-detection adapter.
class ExtractedAction {
  const ExtractedAction({
    required this.id,
    required this.description,
    required this.normalizedDescription,
  });

  final String id;
  final String description;
  final String normalizedDescription;
}
