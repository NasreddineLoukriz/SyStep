import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';
import '../../domain/ports/privacy_guard_port.dart';
import '../../domain/entities/redaction_map.dart';
import '../../domain/entities/crisis_indicator.dart';

/// LocalFallbackGuardAdapter provides privacy protection without external dependencies
/// Used for development/testing or when sycore_guard unavailable
class LocalFallbackGuardAdapter implements PrivacyGuardPort {
  static const _sensitivePatterns = {
    'person': r'\b[A-Z][a-z]+(?:\s[A-Z][a-z]+)*\b',
    'phone': r'\+?\d{1,3}[-.\s]?\d{3}[-.\s]?\d{3}[-.\s]?\d{4}',
    'location': r'\b(city|town|street|avenue|road)\s+[A-Z][a-z]*\b',
    'nin': r'\d{10}',
    'email': r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}',
  };

  static const _crisisKeywords = [
    'suicide',
    'انتحار',
    'self harm',
    'إيذاء ذاتي',
    'hopeless',
    'بلا أمل',
    'want to die',
    'أريد أن أموت',
    'kill myself',
    'أقتل نفسي',
    'no point',
    'بلا فائدة',
    'end it',
    'أنهيها',
    'depression',
    'اكتئاب',
    'depressed',
    'مكتئب',
    'nothing matters',
    'لا شيء مهم',
    'can\'t take it',
    'لا أطيق',
    'give up',
    'استسلام',
    'harm',
    'إيذاء',
  ];

  @override
  Future<RedactionMap> redactSensitiveData(String rawText) async {
    String redacted = rawText;
    final maskingMap = <String, String>{};
    final localValues = <String, String>{};
    int personCount = 0, locationCount = 0, phoneCount = 0;

    // Sort patterns by length (longest first) to avoid token overlaps
    final sortedPatterns = _sensitivePatterns.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    for (final entry in sortedPatterns) {
      final type = entry.key;
      final pattern = entry.value;
      final regex = RegExp(pattern);
      final matches = regex.allMatches(rawText).toList();

      for (final match in matches) {
        final original = match.group(0)!;
        final hash = sha256.convert(original.codeUnits).toString();

        final token = switch (type) {
          'person' => '[PERSON_${++personCount}]',
          'location' => '[LOCATION_${++locationCount}]',
          'phone' => '[PHONE_${++phoneCount}]',
          'email' => '[EMAIL_${maskingMap.length}]',
          'nin' => '[ID_${maskingMap.length}]',
          _ => '[DATA_${maskingMap.length}]',
        };

        // Replace in redacted text
        redacted = redacted.replaceFirst(original, token);
        // Store hash only (never original)
        maskingMap[token] = hash;
        localValues[token] = original; // local, in-memory only
      }
    }

    localValues.removeWhere((token, _) => !redacted.contains(token));

    return RedactionMap(
      original: rawText,
      redacted: redacted,
      maskingMap: maskingMap,
      createdAt: DateTime.now(),
      localValues: localValues,
    );
  }

  @override
  Future<CrisisIndicator?> detectCrisisIndicators(String text) async {
    final lowerText = text.toLowerCase();
    final matchedKeywords = <String>[];

    for (final keyword in _crisisKeywords) {
      if (lowerText.contains(keyword)) {
        matchedKeywords.add(keyword);
      }
    }

    if (matchedKeywords.isEmpty) return null;

    return CrisisIndicator(
      id: const Uuid().v4(),
      detectedText: text,
      matchedKeywords: matchedKeywords,
      severity: (matchedKeywords.length / 5.0).clamp(0.0, 1.0),
      detectedAt: DateTime.now(),
    );
  }

  @override
  Future<String> rehydrateSensitiveData(
    String redactedText,
    RedactionMap redactionMap,
  ) async {
    // Restore tokens from local in-memory values only.
    return redactionMap.rehydrate(redactedText);
  }
}
