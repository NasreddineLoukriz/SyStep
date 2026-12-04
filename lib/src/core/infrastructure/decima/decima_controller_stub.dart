import 'package:flutter/foundation.dart';
import 'package:sycore_guard/sycore_guard.dart';
import 'package:systep/src/core/infrastructure/config/settings_repository.dart';

import 'decima_controller_base.dart';

DecimaController createDecimaController(SettingsRepository settings) =>
    _UnsupportedDecimaController();

class _UnsupportedDecimaController implements DecimaController {
  final ValueNotifier<DecimaState> _state = ValueNotifier(
    const DecimaState(
      phase: DecimaPhase.unsupported,
      supported: false,
      message: 'Decima متاح على Android وLinux فقط.',
    ),
  );

  @override
  ValueListenable<DecimaState> get state => _state;

  @override
  Classifier? get classifier => null;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> downloadAndEnable() async {
    throw UnsupportedError('Decima is not supported on this platform.');
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    if (enabled) throw UnsupportedError('Decima is not supported on this platform.');
  }

  @override
  Future<void> deleteModel() async {}

  @override
  Future<void> dispose() async => _state.dispose();
}
