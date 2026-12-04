/// Result of a privacy-safe Gemini API readiness check.
///
/// The check sends only a fixed health-check prompt, never user text.
enum GeminiApiStatus { ready, missing, invalidOrUnavailable }

class GeminiApiValidation {
  const GeminiApiValidation(this.status);

  final GeminiApiStatus status;

  bool get isReady => status == GeminiApiStatus.ready;

  String get localizedMessage => switch (status) {
        GeminiApiStatus.ready => 'مفتاح Gemini صالح والخدمة جاهزة.',
        GeminiApiStatus.missing => 'لم يُدخل مفتاح Gemini بعد.',
        GeminiApiStatus.invalidOrUnavailable =>
          'تعذّر التحقق من مفتاح Gemini أو النموذج. راجع المفتاح والاتصال.',
      };
}
