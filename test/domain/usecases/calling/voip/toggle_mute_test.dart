import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/calling/voip/toggle_mute.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockVoipRepository voip;
  late MockMetricsRepository metrics;

  setUp(() {
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
  });

  test('toggles mute and tracks it', () async {
    await ToggleMuteVoipCallUseCase()();

    verifyInOrder([
      metrics.track('call-ongoing-mute-toggled'),
      voip.toggleMute(),
    ]);
    verifyNever(voip.toggleHold());
  });

  test('still tracks the toggle when muting fails', () async {
    when(voip.toggleMute()).thenThrow(Exception('no call'));

    await expectLater(ToggleMuteVoipCallUseCase()(), throwsException);

    verify(metrics.track('call-ongoing-mute-toggled')).called(1);
  });
}
