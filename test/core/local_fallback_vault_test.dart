import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:systep/src/core/domain/exceptions/sysstep_exception.dart';
import 'package:systep/src/core/infrastructure/adapters/local_fallback_vault_adapter.dart';

void main() {
  late Directory directory;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('systep_local_vault_test_');
    Hive.init(directory.path);
  });

  setUp(() async {
    if (Hive.isBoxOpen('local_vault')) {
      final box = Hive.box<dynamic>('local_vault');
      await box.clear();
    }
  });

  tearDownAll(() async {
    if (Hive.isBoxOpen('local_vault')) await Hive.box<dynamic>('local_vault').close();
    await directory.delete(recursive: true);
  });

  test('stores a versioned AES-256-GCM envelope, not plaintext or Base64',
      () async {
    final vault = LocalFallbackVaultAdapter();
    await vault.initialize();
    const value = {'original': 'private reflection', 'count': 1};

    await vault.storeEncrypted('reflection_1', value);

    final raw = Hive.box<dynamic>('local_vault').get('reflection_1') as String;
    expect(raw, isNot(contains('private reflection')));
    final envelope = jsonDecode(raw) as Map<String, dynamic>;
    expect(envelope['v'], 1);
    expect(envelope['alg'], 'AES-256-GCM');
    expect(envelope['nonce'], isA<String>());
    expect(envelope['sealed'], isA<String>());
    expect(await vault.retrieveDecrypted('reflection_1'), value);
  });

  test('uses a fresh nonce for each write', () async {
    final vault = LocalFallbackVaultAdapter();
    await vault.initialize();

    await vault.storeEncrypted('a', {'same': 'value'});
    await vault.storeEncrypted('b', {'same': 'value'});

    final box = Hive.box<dynamic>('local_vault');
    final a = jsonDecode(box.get('a') as String) as Map<String, dynamic>;
    final b = jsonDecode(box.get('b') as String) as Map<String, dynamic>;
    expect(a['nonce'], isNot(b['nonce']));
    expect(a['sealed'], isNot(b['sealed']));
  });

  test('rejects tampered ciphertext', () async {
    final vault = LocalFallbackVaultAdapter();
    await vault.initialize();
    await vault.storeEncrypted('entry', {'secret': 'value'});

    final box = Hive.box<dynamic>('local_vault');
    final envelope = jsonDecode(box.get('entry') as String) as Map<String, dynamic>;
    final sealed = envelope['sealed'] as String;
    envelope['sealed'] = '${sealed.startsWith('A') ? 'B' : 'A'}${sealed.substring(1)}';
    await box.put('entry', jsonEncode(envelope));

    expect(() => vault.retrieveDecrypted('entry'), throwsA(isA<VaultException>()));
  });

  test('binds ciphertext to its storage key with associated data', () async {
    final vault = LocalFallbackVaultAdapter();
    await vault.initialize();
    await vault.storeEncrypted('original_key', {'secret': 'value'});

    final box = Hive.box<dynamic>('local_vault');
    await box.put('different_key', box.get('original_key'));

    expect(
      () => vault.retrieveDecrypted('different_key'),
      throwsA(isA<VaultException>()),
    );
  });

  test('migrates a readable legacy Base64 record on first read', () async {
    final box = Hive.box<dynamic>('local_vault');
    final legacyKey = base64Encode(List<int>.generate(32, (index) => index));
    const value = {'legacy': true};
    await box.put('__master_key__', legacyKey);
    await box.put(
      'legacy_entry',
      base64Encode(utf8.encode('${jsonEncode(value)}:$legacyKey')),
    );

    final vault = LocalFallbackVaultAdapter();
    await vault.initialize();
    expect(await vault.retrieveDecrypted('legacy_entry'), value);

    final migrated = jsonDecode(box.get('legacy_entry') as String)
        as Map<String, dynamic>;
    expect(migrated['alg'], 'AES-256-GCM');
  });
}
