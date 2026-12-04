import 'package:hive_flutter/hive_flutter.dart';

/// Minimal key/value store for runtime settings.
///
/// Values are stored as plain strings. NOTE: [HiveSettingsStore] does not
/// encrypt data on disk, so API keys saved here are readable by anyone with
/// access to the device storage. This is a documented limitation.
abstract class SettingsStore {
  String? read(String key);
  Future<void> write(String key, String? value);
}

/// In-memory store, used by tests and as a fallback when Hive is unavailable.
class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore([Map<String, String>? initial])
      : _values = {...?initial};

  final Map<String, String> _values;

  @override
  String? read(String key) => _values[key];

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      _values.remove(key);
    } else {
      _values[key] = value;
    }
  }
}

/// Persists settings in the existing `systep_settings` Hive box.
///
/// `initializeHive()` swallows errors, so the box may not be open. In that
/// case values live in memory only and are lost on restart.
class HiveSettingsStore implements SettingsStore {
  HiveSettingsStore({String boxName = 'systep_settings'})
      : _boxName = boxName;

  final String _boxName;
  final MemorySettingsStore _memory = MemorySettingsStore();

  Box<dynamic>? get _box =>
      Hive.isBoxOpen(_boxName) ? Hive.box<dynamic>(_boxName) : null;

  @override
  String? read(String key) {
    final box = _box;
    if (box == null) return _memory.read(key);
    final value = box.get(key);
    return value is String ? value : null;
  }

  @override
  Future<void> write(String key, String? value) async {
    final box = _box;
    if (box == null) {
      await _memory.write(key, value);
      return;
    }
    if (value == null) {
      await box.delete(key);
    } else {
      await box.put(key, value);
    }
  }
}
