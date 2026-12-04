import '../entities/redaction_map.dart';
import '../entities/crisis_indicator.dart';

/// Abstract port for privacy-focused data processing
/// Wraps sycore_guard (OnDeviceGuard) or local fallback
abstract class PrivacyGuardPort {
  /// Redacts sensitive data
  /// Returns a [RedactionMap] with:
  /// - redacted: Safe text with tokens ([PERSON_1], [LOCATION_1], etc.)
  /// - maskingMap: Maps tokens to SHA256(original) - never stores original
  Future<RedactionMap> redactSensitiveData(String rawText);

  /// Detects crisis indicators in text
  /// Returns [CrisisIndicator] if found, null otherwise
  Future<CrisisIndicator?> detectCrisisIndicators(String text);

  /// Rehydrates redacted text back to original (local only)
  /// Only safe if original RedactionMap is available locally
  Future<String> rehydrateSensitiveData(
    String redactedText,
    RedactionMap redactionMap,
  );
}
