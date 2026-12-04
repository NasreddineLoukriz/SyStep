import 'package:crypto/crypto.dart';
import 'package:sycore_guard/sycore_guard.dart' as guard;

import '../../domain/entities/crisis_indicator.dart';
import '../../domain/entities/redaction_map.dart';
import '../../domain/exceptions/sysstep_exception.dart';
import '../../domain/ports/privacy_guard_port.dart';

/// Adapter around the real `sycore_guard` v0.5.0 egress/ingress pipeline.
///
/// SyStep's policy is deliberately privacy-first:
/// - invariants (T1) block;
/// - health and personal/contextual data (T2/T3) are pseudonymized;
/// - classifier failures fail closed at T1.
///
/// This lets an evening reflection continue with tokens instead of sending raw
/// personal or health values to Gemini. The adapter creates a guard per call,
/// so an optional Decima classifier that becomes ready is used immediately.
class SycoreGuardAdapter implements PrivacyGuardPort {
  SycoreGuardAdapter({guard.Classifier? Function()? classifier})
      : _classifier = classifier;

  final guard.Classifier? Function()? _classifier;

  static const _syStepPolicy = guard.GuardPolicy(
    actions: <guard.GuardTier, guard.GuardAction>{
      guard.GuardTier.t1: guard.GuardAction.block,
      guard.GuardTier.t2: guard.GuardAction.pseudonymize,
      guard.GuardTier.t3: guard.GuardAction.pseudonymize,
      guard.GuardTier.t4: guard.GuardAction.allow,
    },
    // A classifier failure cannot make raw text eligible for transmission.
    failClosedTier: guard.GuardTier.t1,
    ingressFailClosed: true,
    supportSelfHarm: true,
  );

  guard.SycoreGuard _guard() => guard.SycoreGuard(
        policy: _syStepPolicy,
        classifier: _classifier?.call(),
      );

  guard.GuardContext get _context => const guard.GuardContext(
        locale: 'ar',
        // An evening reflection never needs to disclose a raw identifier to
        // produce an empathetic reply.
        intent: guard.GuardIntent.chat,
      );

  @override
  Future<RedactionMap> redactSensitiveData(String rawText) async {
    try {
      final decision = await _guard().check(
        rawText,
        direction: guard.GuardDirection.egress,
        context: _context,
      );
      if (decision.isBlocked || !decision.canBeSent) {
        throw PrivacyException('The local privacy guard held this message.');
      }

      final localValues = decision.maskingMap.entries;
      final maskingMap = <String, String>{
        for (final entry in localValues.entries)
          entry.key: sha256.convert(entry.value.codeUnits).toString(),
      };

      return RedactionMap(
        original: rawText,
        redacted: decision.transformedText,
        maskingMap: maskingMap,
        createdAt: DateTime.now(),
        // Kept only in memory and omitted from RedactionMap.toJson().
        localValues: localValues,
      );
    } on PrivacyException {
      rethrow;
    } catch (_) {
      throw PrivacyException('The local privacy guard could not process text.');
    }
  }

  @override
  Future<CrisisIndicator?> detectCrisisIndicators(String text) async {
    try {
      final decision = await _guard().check(
        text,
        direction: guard.GuardDirection.egress,
        context: _context,
      );
      if (!decision.supportResources) return null;
      return CrisisIndicator(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        // This stays only in memory; it is never logged or sent to Gemini.
        detectedText: text,
        matchedKeywords: decision.findings
            .where((finding) => finding.code == 'SELF_HARM')
            .map((finding) => finding.code)
            .toList(growable: false),
        severity: 1,
        detectedAt: DateTime.now(),
      );
    } catch (_) {
      throw PrivacyException('The local crisis check could not process text.');
    }
  }

  @override
  Future<String> rehydrateSensitiveData(
    String redactedText,
    RedactionMap redactionMap,
  ) async {
    try {
      // Inspect model output before it reaches the user. Ingress failures and
      // blocked output return the guard's safe transformed text; only safe
      // output is rehydrated locally.
      final ingress = await _guard().check(
        redactedText,
        direction: guard.GuardDirection.ingress,
        context: _context,
      );
      if (ingress.isBlocked || ingress.isFailClosed) {
        return ingress.transformedText;
      }
      return _guard().rehydrate(
        ingress.transformedText,
        guard.MaskingMap.of(redactionMap.localValues),
      );
    } catch (_) {
      // Preserve the safe tokenized reply if ingress processing cannot run.
      return redactedText;
    }
  }
}
