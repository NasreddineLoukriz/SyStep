part of 'privacy_cubit.dart';

@freezed
class PrivacyState with _$PrivacyState {
  const factory PrivacyState.initial() = _Initial;
  const factory PrivacyState.loading() = _Loading;
  const factory PrivacyState.loaded({
    required bool isServerConnected,
    required String serverUrl,
    required int sessionCount,
  }) = _Loaded;
  const factory PrivacyState.error(String message) = _Error;
}
