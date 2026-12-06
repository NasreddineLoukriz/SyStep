/// A displayable observation derived from retained local action records.
///
/// The source record IDs preserve the encrypted local provenance used to
/// qualify this pattern. [observationKey] is resolved by presentation to
/// approved localized copy; it is never a score or count.
class GentlePattern {
  const GentlePattern({
    required this.id,
    required this.sourceActionRecordIds,
    required this.firstObservedAt,
    required this.lastObservedAt,
    required this.observationKey,
  });

  final String id;
  final List<String> sourceActionRecordIds;
  final DateTime firstObservedAt;
  final DateTime lastObservedAt;
  final String observationKey;
}
