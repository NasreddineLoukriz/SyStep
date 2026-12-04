import 'decima_controller_base.dart';
import 'decima_controller_stub.dart'
    if (dart.library.io) 'decima_controller_io.dart' as implementation;
import 'package:systep/src/core/infrastructure/config/settings_repository.dart';

export 'decima_controller_base.dart';

/// Creates an Android/Linux controller or a safe unsupported controller on
/// Web and platforms outside the Decima support path.
DecimaController createDecimaController(SettingsRepository settings) =>
    implementation.createDecimaController(settings);
