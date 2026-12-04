import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:systep/src/core/domain/ports/encrypted_storage_port.dart';
import 'package:systep/src/core/infrastructure/adapters/sycore_vault_adapter.dart';
import 'package:systep/src/core/infrastructure/config/settings_repository.dart';

part 'privacy_cubit.freezed.dart';
part 'privacy_state.dart';

class PrivacyCubit extends Cubit<PrivacyState> {
  PrivacyCubit({
    required EncryptedStoragePort encryptedStorage,
    String serverUrl = SettingsRepository.defaultSycoreUrl,
  })  : _encryptedStorage = encryptedStorage,
        _serverUrl = serverUrl,
        super(const PrivacyState.initial());

  final EncryptedStoragePort _encryptedStorage;
  final String _serverUrl;

  /// Load privacy data and server status
  Future<void> loadPrivacyData() async {
    try {
      emit(const PrivacyState.loading());
      
      // Load encrypted sessions
      final keys = await _encryptedStorage.getAllKeys();
      final sessions = <String>[];
      
      for (final key in keys.take(5)) { // Limit to 5 recent
        try {
          final data = await _encryptedStorage.retrieveDecrypted(key);
          if (data != null && data is Map<String, dynamic>) {
            sessions.add(key);
          }
        } catch (e) {
          debugPrint('Error loading session $key: $e');
        }
      }
      
      final isServerConnected = _encryptedStorage is SyCoreVaultAdapter &&
          _encryptedStorage.isServerConnected;
      emit(PrivacyState.loaded(
        isServerConnected: isServerConnected,
        serverUrl: _serverUrl,
        sessionCount: sessions.length,
      ));
    } catch (e) {
      emit(PrivacyState.error(e.toString()));
    }
  }
}
