import '../entities/crisis_indicator.dart';
import '../entities/support_card.dart';

/// Abstract port for crisis detection and support resources
abstract class CrisisDetectionPort {
  /// Analyzes text for crisis indicators
  Future<CrisisIndicator?> analyzeCrisisIndicators(String text);

  /// Gets localized support resources
  Future<SupportCard> getSupportResources(String locale);

  /// Logs crisis detection locally (for audit trail)
  Future<void> logCrisisDetection(CrisisIndicator indicator);
}
