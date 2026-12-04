import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/infrastructure/decima/decima_controller.dart';

void main() {
  test('Decima state reports progress only with a known total', () {
    const unknown = DecimaState(
      phase: DecimaPhase.downloading,
      supported: true,
    );
    expect(unknown.progress, isNull);

    const halfway = DecimaState(
      phase: DecimaPhase.downloading,
      supported: true,
      downloadedBytes: 50,
      totalBytes: 100,
    );
    expect(halfway.progress, 0.5);
    expect(halfway.isBusy, isTrue);
  });

  test('only ready is reported as ready', () {
    for (final phase in DecimaPhase.values) {
      final state = DecimaState(phase: phase, supported: true);
      expect(state.isReady, phase == DecimaPhase.ready, reason: '$phase');
    }
  });

  test('copyWith preserves immutable state values', () {
    const initial = DecimaState(
      phase: DecimaPhase.missingFiles,
      supported: true,
      message: 'missing',
    );
    final next = initial.copyWith(
      phase: DecimaPhase.downloading,
      downloadedBytes: 10,
      totalBytes: 20,
      clearMessage: true,
    );

    expect(next.phase, DecimaPhase.downloading);
    expect(next.downloadedBytes, 10);
    expect(next.totalBytes, 20);
    expect(next.message, isNull);
    expect(initial.phase, DecimaPhase.missingFiles);
  });
}
