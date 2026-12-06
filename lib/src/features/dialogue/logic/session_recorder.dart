import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:systep/src/core/domain/ports/encrypted_storage_port.dart';

/// The non-sensitive reference to one encrypted local session.
///
/// This intentionally contains neither reflection nor reply text. Consumers
/// can use it to associate other local records with an encrypted session
/// without accessing the Privacy Shield snapshot.
@immutable
class SessionProvenance {
  const SessionProvenance({required this.sessionId, required this.recordedAt});

  /// ID of the encrypted session record.
  final String sessionId;

  /// Time at which the encrypted session was recorded.
  final DateTime recordedAt;
}

/// One exchange as shown in the Privacy Shield:
/// original text -> redacted text -> encrypted record.
@immutable
class SessionSnapshot {
  const SessionSnapshot({
    required this.id,
    required this.original,
    required this.redacted,
    required this.replyRedacted,
    required this.reply,
    required this.encryptedText,
    required this.createdAt,
  });

  final String id;

  /// What the user typed. Stays on the device.
  final String original;

  /// What the dialogue engine received.
  final String redacted;

  /// The engine's reply exactly as received (may contain tokens).
  final String replyRedacted;

  /// The reply after local rehydration, as displayed to the user.
  final String reply;

  /// The stored (encrypted) record as returned by the storage adapter.
  /// Empty when it could not be read back.
  final String encryptedText;

  final DateTime createdAt;

  /// A reference suitable for associating local records with this session.
  ///
  /// The reference deliberately excludes every text field held by the Privacy
  /// Shield snapshot.
  SessionProvenance get provenance =>
      SessionProvenance(sessionId: id, recordedAt: createdAt);
}

/// Saves each exchange through [EncryptedStoragePort] and exposes the latest
/// one for the Privacy Shield tab.
///
/// The storage is resolved lazily on every call, so a re-registered adapter
/// (for example after the SyCore URL changed) is picked up immediately.
///
/// The original text is written only to the encrypted storage on the device
/// (or sealed for the SyCore server). It is never given to the dialogue engine.
class SessionRecorder {
  SessionRecorder(this._storage);

  final EncryptedStoragePort Function() _storage;

  static const String keyPrefix = 'session_';

  /// The most recent session, or null if none has been recorded or loaded.
  final ValueNotifier<SessionSnapshot?> latest = ValueNotifier(null);

  /// Encrypts and stores one exchange, then publishes it as [latest].
  /// Throws if the storage rejects the write.
  Future<SessionSnapshot> record({
    required String original,
    required String redacted,
    required String replyRedacted,
    required String reply,
  }) async {
    final storage = _storage();
    final createdAt = DateTime.now();
    final id = createdAt.microsecondsSinceEpoch.toString();
    final key = '$keyPrefix$id';

    await storage.storeEncrypted(key, {
      'id': id,
      'createdAt': createdAt.toIso8601String(),
      'original': original,
      'redacted': redacted,
      'replyRedacted': replyRedacted,
      'reply': reply,
    });

    final snapshot = SessionSnapshot(
      id: id,
      original: original,
      redacted: redacted,
      replyRedacted: replyRedacted,
      reply: reply,
      encryptedText: await _readEncrypted(storage, key),
      createdAt: createdAt,
    );
    latest.value = snapshot;
    return snapshot;
  }

  /// Deletes one persisted encrypted session by its stable reflection ID.
  ///
  /// The returned ID is the exact accepted persisted ID. Callers can pass it
  /// to dependent local cleanup only after this encrypted deletion succeeds.
  Future<String> deletePersistedSession(String sessionId) async {
    if (sessionId.trim().isEmpty) {
      throw ArgumentError.value(sessionId, 'sessionId', 'must not be empty');
    }

    await _storage().delete('$keyPrefix$sessionId');
    if (latest.value?.id == sessionId) {
      latest.value = null;
    }
    return sessionId;
  }

  /// Loads the newest stored session, if any. Safe to call repeatedly.
  /// Returns null (and keeps [latest] unchanged) if nothing can be read.
  Future<SessionSnapshot?> loadLatest() async {
    try {
      final storage = _storage();
      final keys =
          (await storage.getAllKeys())
              .where((k) => k.startsWith(keyPrefix))
              .toList()
            ..sort();
      if (keys.isEmpty) return null;

      final key = keys.last;
      final data = await storage.retrieveDecrypted(key);
      if (data is! Map) return null;

      final snapshot = SessionSnapshot(
        id: '${data['id'] ?? key.substring(keyPrefix.length)}',
        original: '${data['original'] ?? ''}',
        redacted: '${data['redacted'] ?? ''}',
        replyRedacted: '${data['replyRedacted'] ?? ''}',
        reply: '${data['reply'] ?? ''}',
        encryptedText: await _readEncrypted(storage, key),
        createdAt: DateTime.tryParse('${data['createdAt']}') ?? DateTime.now(),
      );
      latest.value = snapshot;
      return snapshot;
    } catch (_) {
      return null;
    }
  }

  Future<String> _readEncrypted(
    EncryptedStoragePort storage,
    String key,
  ) async {
    try {
      final bytes = await storage.getEncryptedBytes(key);
      return base64Url.encode(bytes);
    } catch (_) {
      return '';
    }
  }
}
