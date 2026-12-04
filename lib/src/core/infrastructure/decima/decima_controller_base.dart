import 'package:flutter/foundation.dart';
import 'package:sycore_guard/sycore_guard.dart';

/// Lifecycle of the optional local Decima model.
enum DecimaPhase {
  unsupported,
  disabled,
  missingFiles,
  downloading,
  warming,
  ready,
  error,
}

@immutable
class DecimaState {
  const DecimaState({
    required this.phase,
    required this.supported,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.message,
  });

  final DecimaPhase phase;
  final bool supported;
  final int downloadedBytes;
  final int totalBytes;

  /// Safe local status only. Never contains message text or API keys.
  final String? message;

  bool get isReady => phase == DecimaPhase.ready;
  bool get isBusy =>
      phase == DecimaPhase.downloading || phase == DecimaPhase.warming;
  bool get hasFiles =>
      phase == DecimaPhase.warming || phase == DecimaPhase.ready;
  double? get progress => totalBytes <= 0 ? null : downloadedBytes / totalBytes;

  DecimaState copyWith({
    DecimaPhase? phase,
    bool? supported,
    int? downloadedBytes,
    int? totalBytes,
    String? message,
    bool clearMessage = false,
  }) =>
      DecimaState(
        phase: phase ?? this.phase,
        supported: supported ?? this.supported,
        downloadedBytes: downloadedBytes ?? this.downloadedBytes,
        totalBytes: totalBytes ?? this.totalBytes,
        message: clearMessage ? null : (message ?? this.message),
      );
}

/// Platform-neutral API for the optional Decima PII model.
///
/// Implementations never download automatically. The user explicitly starts
/// the download from Settings. [classifier] is null when Decima is disabled,
/// unavailable, or still missing its files; the core rules remain active.
abstract class DecimaController {
  ValueListenable<DecimaState> get state;
  Classifier? get classifier;

  Future<void> initialize();
  Future<void> downloadAndEnable();
  Future<void> setEnabled(bool enabled);
  Future<void> deleteModel();
  Future<void> dispose();
}
