import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/domain/entities/redaction_map.dart';
import 'package:systep/src/core/domain/ports/privacy_guard_port.dart';
import 'package:systep/src/core/infrastructure/adapters/local_fallback_guard_adapter.dart';
import 'package:systep/src/core/infrastructure/adapters/sycore_guard_adapter.dart';

/// Tests the REAL local guards (no fakes, no network).
void main() {
  final guards = <String, PrivacyGuardPort Function()>{
    'SycoreGuardAdapter': SycoreGuardAdapter.new,
    'LocalFallbackGuardAdapter': LocalFallbackGuardAdapter.new,
  };

  for (final entry in guards.entries) {
    group(entry.key, () {
      late PrivacyGuardPort guard;
      setUp(() => guard = entry.value());

      test('removes a Latin name, a phone number and an email', () async {
        const raw = 'My friend Ahmed called 0550123456, write to ahmed@example.com';
        final map = await guard.redactSensitiveData(raw);

        expect(map.redacted, isNot(contains('Ahmed')));
        expect(map.redacted, isNot(contains('0550123456')));
        expect(map.redacted, isNot(contains('ahmed@example.com')));
        expect(map.redacted, contains('['));
        expect(map.localValues, isNotEmpty);
        expect(map.original, raw);
      });

      test('text without sensitive data is unchanged', () async {
        const raw = 'شربت كوب ماء اليوم';
        final map = await guard.redactSensitiveData(raw);

        expect(map.redacted, raw);
        expect(map.localValues, isEmpty);
      });

      test('maskingMap holds SHA-256 hashes, never the values', () async {
        final map = await guard.redactSensitiveData('Call Sara on 0550123456');

        expect(map.maskingMap, isNotEmpty);
        for (final hash in map.maskingMap.values) {
          expect(hash, matches(RegExp(r'^[0-9a-f]{64}$')));
        }
        expect(map.maskingMap.values, isNot(contains('0550123456')));
      });

      test('localValues are never serialized', () async {
        final map = await guard.redactSensitiveData('Call Sara on 0550123456');
        expect(map.localValues, isNotEmpty);

        final json = map.toJson();
        expect(json.containsKey('localValues'), isFalse);
        expect(json['maskingMap'].toString(), isNot(contains('Sara')));
      });

      test('localValues only contain tokens present in the redacted text',
          () async {
        final map =
            await guard.redactSensitiveData('Ask Omar, phone 0550123456 now');

        for (final token in map.localValues.keys) {
          expect(map.redacted, contains(token));
        }
      });

      test('rehydrates tokens in an assistant reply, locally', () async {
        const raw = 'Call Sara on 0550123456';
        final map = await guard.redactSensitiveData(raw);
        final token = map.localValues.entries
            .firstWhere((e) => e.value == '0550123456')
            .key;

        final restored = await guard.rehydrateSensitiveData(
          'The saved contact is $token.',
          map,
        );

        expect(restored, 'The saved contact is 0550123456.');
      });

      test('rehydration returns the reply, not the whole original text',
          () async {
        final map = await guard.redactSensitiveData('I met Karim today');
        final restored =
            await guard.rehydrateSensitiveData('no tokens here', map);

        expect(restored, 'no tokens here');
      });

      test('unknown tokens are left untouched', () async {
        final map = await guard.redactSensitiveData('I met Karim today');
        final restored =
            await guard.rehydrateSensitiveData('hello [PERSON_99]', map);

        expect(restored, 'hello [PERSON_99]');
      });

      test('detects English and Arabic crisis phrases', () async {
        expect(
          await guard.detectCrisisIndicators('I feel hopeless and want to die'),
          isNotNull,
        );
        expect(await guard.detectCrisisIndicators('أفكر في الانتحار'), isNotNull);
        expect(await guard.detectCrisisIndicators('يوم عادي وجميل'), isNull);
      });
    });
  }

  group('Arabic rule coverage', () {
    test('Arabic kinship/context rules pseudonymize a named person', () async {
      final map = await SycoreGuardAdapter()
          .redactSensitiveData('قابلت صديقي محمد أمس');

      expect(map.redacted, isNot(contains('محمد')));
      expect(map.localValues.values.any((value) => value.contains('محمد')), isTrue);
    });
  });

  group('RedactionMap.rehydrate', () {
    test('replaces longer tokens first', () {
      final map = RedactionMap(
        original: '',
        redacted: '',
        maskingMap: const {},
        createdAt: DateTime(2026),
        localValues: const {'[PERSON_1]': 'Ann', '[PERSON_10]': 'Bob'},
      );

      expect(map.rehydrate('[PERSON_10] and [PERSON_1]'), 'Bob and Ann');
    });
  });
}
