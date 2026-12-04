import 'package:hive_flutter/hive_flutter.dart';
import '../../domain/ports/crisis_detection_port.dart';
import '../../domain/ports/privacy_guard_port.dart';
import '../../domain/entities/crisis_indicator.dart';
import '../../domain/entities/support_card.dart';
import '../../domain/entities/support_card.dart' as support;

/// LocalCrisisDetection provides crisis detection and localized support resources
class LocalCrisisDetection implements CrisisDetectionPort {
  late Box<dynamic> _crisisBox;
  final PrivacyGuardPort _privacyGuard;

  LocalCrisisDetection({required PrivacyGuardPort privacyGuard})
      : _privacyGuard = privacyGuard {
    _initialize();
  }

  Future<void> _initialize() async {
    _crisisBox = await Hive.openBox('crisis_logs');
  }

  @override
  Future<CrisisIndicator?> analyzeCrisisIndicators(String text) async {
    return await _privacyGuard.detectCrisisIndicators(text);
  }

  @override
  Future<SupportCard> getSupportResources(String locale) async {
    if (locale.startsWith('ar')) {
      return _getArabicResources();
    }
    return _getEnglishResources();
  }

  SupportCard _getArabicResources() {
    return SupportCard(
      locale: 'ar',
      resources: [
        support.SupportResource(
          label: 'الرقم الموحد للأزمات (السعودية)',
          value: '+966-920-003344',
          type: support.SupportResourceType.phone,
        ),
        support.SupportResource(
          label: 'مركز الملك سلمان (الجزائر)',
          value: '+213-21-90-55-55',
          type: support.SupportResourceType.phone,
        ),
        support.SupportResource(
          label: 'الخط الساخن الوطني',
          value: '15',
          type: support.SupportResourceType.phone,
        ),
        support.SupportResource(
          label: 'موقع سلامتي',
          value: 'https://salamati.org',
          type: support.SupportResourceType.link,
        ),
        support.SupportResource(
          label: 'تطبيق الدعم النفسي',
          value: 'mental-support',
          type: support.SupportResourceType.app,
        ),
      ],
      empathyMessage:
          'نحن هنا من أجلك. أنت لست وحدك في هذا. اتصل بنا أو تحدث معنا - لا تردد. 💙',
    );
  }

  SupportCard _getEnglishResources() {
    return SupportCard(
      locale: 'en',
      resources: [
        support.SupportResource(
          label: 'National Suicide Prevention Lifeline',
          value: '+1-988',
          type: support.SupportResourceType.phone,
        ),
        support.SupportResource(
          label: 'Crisis Text Line',
          value: 'Text HOME to 741741',
          type: support.SupportResourceType.link,
        ),
        support.SupportResource(
          label: 'International Association for Suicide Prevention',
          value: 'https://www.iasp.info/resources/Crisis_Centres/',
          type: support.SupportResourceType.link,
        ),
        support.SupportResource(
          label: 'Mental Health Support Chat',
          value: 'mental-support-chat',
          type: support.SupportResourceType.app,
        ),
      ],
      empathyMessage:
          'You are not alone in this. We care about you. Please reach out to us or the resources above. 💙',
    );
  }

  @override
  Future<void> logCrisisDetection(CrisisIndicator indicator) async {
    try {
      await _crisisBox.put(
        'crisis_${indicator.id}',
        {
          'id': indicator.id,
          'detectedAt': indicator.detectedAt.toIso8601String(),
          'severity': indicator.severity,
          'matchedKeywords': indicator.matchedKeywords,
        },
      );
    } catch (e) {
      // Silent fail
    }
  }
}
