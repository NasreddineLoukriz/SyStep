import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sycore_guard/sycore_guard.dart';
import 'package:sycore_guard_decima/sycore_guard_decima.dart';
import 'package:systep/src/core/infrastructure/config/settings_repository.dart';

import 'decima_controller_base.dart';

DecimaController createDecimaController(SettingsRepository settings) =>
    _IoDecimaController(settings);

class _ModelFile {
  const _ModelFile(this.relativePath, this.bytes);

  final String relativePath;
  final int bytes;
}

/// Downloads and warms Decima only on Android and Linux.
///
/// The model is pinned to a Hugging Face commit, stored outside the app bundle,
/// and downloaded only after an explicit Settings action. A partial download is
/// kept in a `.part` file and never treated as a usable model.
class _IoDecimaController implements DecimaController {
  _IoDecimaController(this._settings)
      : _supported = Platform.isAndroid || Platform.isLinux,
        _state = ValueNotifier(
          DecimaState(
            phase: (Platform.isAndroid || Platform.isLinux)
                ? DecimaPhase.disabled
                : DecimaPhase.unsupported,
            supported: Platform.isAndroid || Platform.isLinux,
            message: (Platform.isAndroid || Platform.isLinux)
                ? null
                : 'Decima متاح على Android وLinux فقط.',
          ),
        );

  static const _repository = 'amyrmahdy/decima-pii';

  /// Pin the exact model commit. Never download mutable `main` in production.
  static const _revision = '75f73aa00bb09a6e74af679e8a1ad0cf27e7d585';
  static const _directoryName = 'decima-pii-v0.2.1';
  static const _modelBytes = 147565520;
  static const _tokenizerBytes = 34363286;
  static const _metadataBytes = 1379;

  static const _files = <_ModelFile>[
    _ModelFile('tokenizer.json', _tokenizerBytes),
    _ModelFile('pii_meta.json', _metadataBytes),
    _ModelFile('onnx/model_nbits8.onnx', _modelBytes),
  ];

  final SettingsRepository _settings;
  final bool _supported;
  final ValueNotifier<DecimaState> _state;
  DecimaWarmUp? _warmUp;
  bool _disposed = false;

  @override
  ValueListenable<DecimaState> get state => _state;

  /// The classifier is usable during warm-up. Before it is ready, the Decima
  /// package deliberately returns model-unavailable and the core rules decide.
  @override
  Classifier? get classifier =>
      _settings.decimaEnabled && _supported ? _warmUp?.classifier : null;

  int get _totalBytes => _files.fold(0, (total, file) => total + file.bytes);

  @override
  Future<void> initialize() async {
    if (!_supported || _disposed) return;
    if (!_settings.decimaEnabled) {
      _publish(const DecimaState(
        phase: DecimaPhase.disabled,
        supported: true,
      ));
      return;
    }
    if (!await _hasCompleteModel()) {
      _publish(const DecimaState(
        phase: DecimaPhase.missingFiles,
        supported: true,
        message: 'ملفات Decima غير مثبتة بعد.',
      ));
      return;
    }
    _startWarmUp();
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    if (!_supported) {
      throw UnsupportedError('Decima is supported on Android and Linux only.');
    }
    if (_disposed) return;
    if (!enabled) {
      await _settings.saveDecimaEnabled(false);
      await _disposeWarmUp();
      _publish(const DecimaState(
        phase: DecimaPhase.disabled,
        supported: true,
      ));
      return;
    }

    await _settings.saveDecimaEnabled(true);
    if (!await _hasCompleteModel()) {
      _publish(const DecimaState(
        phase: DecimaPhase.missingFiles,
        supported: true,
        message: 'نزّل ملفات Decima أولاً.',
      ));
      return;
    }
    _startWarmUp();
  }

  @override
  Future<void> downloadAndEnable() async {
    if (!_supported) {
      throw UnsupportedError('Decima is supported on Android and Linux only.');
    }
    if (_disposed || _state.value.isBusy) return;

    final root = await _modelDirectory();
    await root.create(recursive: true);
    var downloaded = 0;
    for (final file in _files) {
      final target = File(_join(root.path, file.relativePath));
      if (await _isComplete(target, file.bytes)) {
        downloaded += file.bytes;
      }
    }
    _publish(DecimaState(
      phase: DecimaPhase.downloading,
      supported: true,
      downloadedBytes: downloaded,
      totalBytes: _totalBytes,
    ));

    try {
      for (final file in _files) {
        final target = File(_join(root.path, file.relativePath));
        if (await _isComplete(target, file.bytes)) continue;
        downloaded = await _download(file, target, downloaded);
      }
      await _settings.saveDecimaEnabled(true);
      _startWarmUp();
    } catch (_) {
      // Do not expose network or filesystem diagnostics in the UI.
      _publish(const DecimaState(
        phase: DecimaPhase.error,
        supported: true,
        message: 'تعذّر تنزيل Decima. تحقّق من الاتصال والمساحة ثم حاول مجددًا.',
      ));
    }
  }

  @override
  Future<void> deleteModel() async {
    if (!_supported || _disposed) return;
    await _settings.saveDecimaEnabled(false);
    await _disposeWarmUp();
    final root = await _modelDirectory();
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
    _publish(const DecimaState(
      phase: DecimaPhase.disabled,
      supported: true,
    ));
  }

  Future<int> _download(_ModelFile file, File target, int completed) async {
    await target.parent.create(recursive: true);
    final partial = File('${target.path}.part');
    if (await partial.exists()) await partial.delete();

    final uri = Uri.https(
      'huggingface.co',
      '/$_repository/resolve/$_revision/${file.relativePath}',
      const {'download': 'true'},
    );
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await client.getUrl(uri);
      request.followRedirects = true;
      request.maxRedirects = 5;
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Unexpected model response', uri: uri);
      }

      final sink = partial.openWrite(mode: FileMode.writeOnly);
      var current = completed;
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          current += chunk.length;
          _publish(DecimaState(
            phase: DecimaPhase.downloading,
            supported: true,
            downloadedBytes: current,
            totalBytes: _totalBytes,
          ));
        }
      } finally {
        await sink.close();
      }

      if (!await _isComplete(partial, file.bytes)) {
        throw StateError('Downloaded file did not match the pinned size.');
      }
      if (await target.exists()) await target.delete();
      await partial.rename(target.path);
      return current;
    } finally {
      client.close(force: true);
    }
  }

  void _startWarmUp() {
    if (_disposed || _warmUp != null) return;
    _publish(const DecimaState(
      phase: DecimaPhase.warming,
      supported: true,
      message: 'يجري تحميل Decima محليًا. القواعد الأساسية تعمل الآن.',
    ));
    unawaited(_startWarmUpAsync());
  }

  Future<void> _startWarmUpAsync() async {
    try {
      final root = await _modelDirectory();
      if (_disposed) return;
      final warmUp = DecimaWarmUp(modelDirectory: root.path);
      _warmUp = warmUp;
      await warmUp.ready;
      if (_disposed) return;
      if (warmUp.isReady) {
        _publish(const DecimaState(
          phase: DecimaPhase.ready,
          supported: true,
          message: 'Decima جاهز محليًا.',
        ));
      } else {
        await _disposeWarmUp();
        _publish(const DecimaState(
          phase: DecimaPhase.error,
          supported: true,
          message: 'تعذّر تحميل Decima؛ تعمل القواعد الأساسية فقط.',
        ));
      }
    } catch (_) {
      await _disposeWarmUp();
      if (!_disposed) {
        _publish(const DecimaState(
          phase: DecimaPhase.error,
          supported: true,
          message: 'تعذّر تحميل Decima؛ تعمل القواعد الأساسية فقط.',
        ));
      }
    }
  }

  Future<void> _disposeWarmUp() async {
    final warmUp = _warmUp;
    _warmUp = null;
    if (warmUp != null) await warmUp.dispose();
  }

  Future<Directory> _modelDirectory() async {
    final support = await getApplicationSupportDirectory();
    return Directory(_join(support.path, _directoryName));
  }

  Future<bool> _hasCompleteModel() async {
    final root = await _modelDirectory();
    for (final file in _files) {
      if (!await _isComplete(File(_join(root.path, file.relativePath)), file.bytes)) {
        return false;
      }
    }
    return true;
  }

  Future<bool> _isComplete(File file, int expectedBytes) async =>
      await file.exists() && await file.length() == expectedBytes;

  String _join(String root, String relative) =>
      '$root${Platform.pathSeparator}${relative.replaceAll('/', Platform.pathSeparator)}';

  void _publish(DecimaState next) {
    if (!_disposed) _state.value = next;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _disposeWarmUp();
    _state.dispose();
  }
}
