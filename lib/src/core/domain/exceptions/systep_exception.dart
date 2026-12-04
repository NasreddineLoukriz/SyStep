abstract class SyStepException implements Exception {
  final String message;
  SyStepException(this.message);

  @override
  String toString() => message;
}

class PrivacyException extends SyStepException {
  PrivacyException(super.message);
}

class VaultException extends SyStepException {
  VaultException(super.message);
}

class CrisisDetectedException extends SyStepException {
  final Map<String, dynamic>? crisisData;
  CrisisDetectedException(super.message, {this.crisisData});
}

class DialogueException extends SyStepException {
  DialogueException(super.message);
}

class HabitException extends SyStepException {
  HabitException(super.message);
}
