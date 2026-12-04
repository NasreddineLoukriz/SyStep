part of 'dialogue_cubit.dart';

@freezed
class DialogueState with _$DialogueState {
  const factory DialogueState.initial() = _Initial;
  const factory DialogueState.loading() = _Loading;
  const factory DialogueState.loaded(List<DialogueSession> sessions) = _Loaded;
  const factory DialogueState.sessionCreated(DialogueSession session) = _SessionCreated;
  const factory DialogueState.messageAdded(DialogueSession session) = _MessageAdded;
  const factory DialogueState.error(String message) = _Error;
}
