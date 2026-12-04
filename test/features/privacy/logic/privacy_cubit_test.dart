import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/features/privacy/logic/cubit/privacy_cubit.dart';

import '../../../helpers/fakes.dart';

void main() {
  test('local storage never reports a SyCore server connection', () async {
    final cubit = PrivacyCubit(
      encryptedStorage: MemoryEncryptedStorage(),
      serverUrl: 'http://127.0.0.1:8787',
    );

    await cubit.loadPrivacyData();

    cubit.state.when(
      initial: () => fail('Expected loaded state'),
      loading: () => fail('Expected loaded state'),
      error: (message) => fail('Unexpected error: $message'),
      loaded: (isServerConnected, serverUrl, sessionCount) {
        expect(isServerConnected, isFalse);
        expect(serverUrl, 'http://127.0.0.1:8787');
        expect(sessionCount, 0);
      },
    );

    await cubit.close();
  });
}
