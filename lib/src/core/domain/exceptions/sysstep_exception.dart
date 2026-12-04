/// Base exception for all SyStep errors
abstract class SyStepException implements Exception {
  /// Error message
  final String message;

  SyStepException(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

/// Exception for privacy guard related errors
class PrivacyException extends SyStepException {
  PrivacyException(super.message);
}

/// Exception for vault/encryption related errors
class VaultException extends SyStepException {
  VaultException(super.message);
}

/// Exception thrown when crisis is detected
class CrisisDetectedException extends SyStepException {
  /// The detected crisis indicator
  final Map<String, dynamic> indicator;

  CrisisDetectedException(this.indicator)
      : super('Mental health crisis detected');
}

/// Exception for dialogue generation errors
class DialogueException extends SyStepException {
  DialogueException(super.message);
}

/// Exception for habit detection errors
class HabitDetectionException extends SyStepException {
  HabitDetectionException(super.message);
}

/// Exception for crisis detection errors
class CrisisDetectionException extends SyStepException {
  CrisisDetectionException(super.message);
}
