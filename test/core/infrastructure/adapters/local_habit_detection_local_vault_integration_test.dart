import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:systep/src/core/domain/ports/encrypted_storage_port.dart';
import 'package:systep/src/core/infrastructure/adapters/local_fallback_vault_adapter.dart';
import 'package:systep/src/core/infrastructure/adapters/local_habit_detection.dart';

void main() {
  const vaultBoxName = 'local_vault';
  late Directory directory;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp(
      'systep_gentle_patterns_integration_',
    );
    Hive.init(directory.path);
  });

  setUp(() async {
    if (Hive.isBoxOpen(vaultBoxName)) {
      await Hive.box<dynamic>(vaultBoxName).clear();
    }
  });

  tearDownAll(() async {
    if (Hive.isBoxOpen(vaultBoxName)) {
      await Hive.box<dynamic>(vaultBoxName).close();
    }
    await directory.delete(recursive: true);
  });

  test(
    'local vault alone extracts, reviews, saves, and displays a qualifying observation',
    () async {
      final evaluatedAt = DateTime.utc(2026, 3, 20, 21);
      final vault = LocalFallbackVaultAdapter();
      await vault.initialize();
      final detection = LocalHabitDetection(
        vault: vault,
        clock: () => evaluatedAt,
      );

      for (final entry in <(String, DateTime)>[
        ('reflection-one', evaluatedAt.subtract(const Duration(days: 6))),
        ('reflection-two', evaluatedAt.subtract(const Duration(days: 3))),
        ('reflection-three', evaluatedAt.subtract(const Duration(days: 1))),
      ]) {
        final candidates = await detection.extractActions(
          reflection: 'I took a short walk.',
          reflectedAt: entry.$2,
        );

        // The review decision is local: only the selected candidate is saved.
        expect(candidates, hasLength(1));
        expect(candidates.single.description, 'I took a short walk');
        await detection.saveAcceptedActions(
          reflectionId: entry.$1,
          reflectedAt: entry.$2,
          accepted: candidates,
        );
      }

      final actionKeys = (await vault.getAllKeys())
          .where((key) => key.startsWith('gentle_action_v1_'))
          .toList();
      expect(actionKeys, hasLength(3));
      for (final key in actionKeys) {
        expect(key.length, lessThanOrEqualTo(64));
        expect(
          RegExp(r'^gentle_action_v1_[A-Za-z0-9_-]{32}$').hasMatch(key),
          isTrue,
        );
        final envelope = utf8.decode(await vault.getEncryptedBytes(key));
        expect(envelope, isNot(contains('I took a short walk')));
        expect(jsonDecode(envelope), containsPair('alg', 'AES-256-GCM'));
      }

      final patterns = await detection.detectGentlePatterns(
        evaluatedAt: evaluatedAt,
      );

      expect(patterns, hasLength(1));
      expect(patterns.single.sourceActionRecordIds, hasLength(3));
      expect(patterns.single.observationKey, 'gentlePatternObservation');
    },
  );

  test(
    'opaque encrypted synchronization restores hidden state without altering records',
    () async {
      final evaluatedAt = DateTime.utc(2026, 3, 20, 21);
      const sharedVaultPassphrase = 'test-only shared vault passphrase';
      final sourceVault = LocalFallbackVaultAdapter();
      await sourceVault.initialize();
      await sourceVault.storeMasterKey(sharedVaultPassphrase);
      final sourceDetection = LocalHabitDetection(
        vault: sourceVault,
        clock: () => evaluatedAt,
      );
      await _saveAcceptedWalks(sourceDetection, evaluatedAt: evaluatedAt);

      final sourcePattern = (await sourceDetection.detectGentlePatterns(
        evaluatedAt: evaluatedAt,
      )).single;
      await sourceDetection.hidePattern(sourcePattern.id);
      final hiddenKey = 'gentle_pattern_hidden_v1_${sourcePattern.id}';
      expect(hiddenKey.length, lessThanOrEqualTo(64));
      expect(
        RegExp(
          r'^gentle_pattern_hidden_v1_[A-Za-z0-9_-]{32}$',
        ).hasMatch(hiddenKey),
        isTrue,
      );
      final sourceHiddenEnvelope = await sourceVault.getEncryptedBytes(
        hiddenKey,
      );
      expect(
        utf8.decode(sourceHiddenEnvelope),
        isNot(contains(sourcePattern.id)),
      );

      final replica = await _OpaqueEncryptedReplica.capture(sourceVault);
      expect(replica.records[hiddenKey], sourceHiddenEnvelope);

      // The replica handles only raw encrypted records. Recreating the local
      // vault with its existing key then restoring those bytes models the
      // optional blind-server handoff without changing its record format.
      await Hive.box<dynamic>(vaultBoxName).clear();
      final restoredVault = LocalFallbackVaultAdapter();
      await restoredVault.initialize();
      await restoredVault.storeMasterKey(sharedVaultPassphrase);
      await replica.restoreInto(Hive.box<dynamic>(vaultBoxName));

      expect(
        await restoredVault.getEncryptedBytes(hiddenKey),
        sourceHiddenEnvelope,
      );
      final restoredDetection = LocalHabitDetection(
        vault: restoredVault,
        clock: () => evaluatedAt,
      );
      expect(await restoredDetection.loadHiddenPatternIds(), {
        sourcePattern.id,
      });
      expect(
        await restoredDetection.detectGentlePatterns(evaluatedAt: evaluatedAt),
        isEmpty,
      );

      await restoredDetection.restorePattern(sourcePattern.id);
      expect(
        await restoredDetection.detectGentlePatterns(evaluatedAt: evaluatedAt),
        hasLength(1),
      );
    },
  );
}

Future<void> _saveAcceptedWalks(
  LocalHabitDetection detection, {
  required DateTime evaluatedAt,
}) async {
  for (var index = 0; index < 3; index++) {
    final reflectedAt = evaluatedAt.subtract(Duration(days: index + 1));
    final candidates = await detection.extractActions(
      reflection: 'I took a short walk.',
      reflectedAt: reflectedAt,
    );
    await detection.saveAcceptedActions(
      reflectionId: 'reflection-$index',
      reflectedAt: reflectedAt,
      accepted: candidates,
    );
  }
}

/// Captures the unchanged encrypted values a blind synchronization service can
/// transport. It intentionally has no access to decrypted action or hidden
/// state payloads.
class _OpaqueEncryptedReplica {
  _OpaqueEncryptedReplica(this.records);

  final Map<String, Uint8List> records;

  static Future<_OpaqueEncryptedReplica> capture(
    EncryptedStoragePort source,
  ) async {
    final records = <String, Uint8List>{};
    for (final key in await source.getAllKeys()) {
      records[key] = await source.getEncryptedBytes(key);
    }
    return _OpaqueEncryptedReplica(records);
  }

  Future<void> restoreInto(Box<dynamic> destination) async {
    for (final entry in records.entries) {
      await destination.put(entry.key, utf8.decode(entry.value));
    }
  }
}
