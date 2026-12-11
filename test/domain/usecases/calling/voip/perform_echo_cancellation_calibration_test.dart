import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/calling/voip/perform_echo_cancellation_calibration.dart';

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

  test('performs the calibration and tracks it once completed', () async {
    final calibration = Completer<void>();
    when(
      voip.performEchoCancellationCalibration(),
    ).thenAnswer((_) => calibration.future);

    final result = PerformEchoCancellationCalibrationUseCase()();
    await pumpEventQueue();
    verifyNever(metrics.track(any));

    calibration.complete();
    await result;

    verify(
      metrics.track('echo-cancellation-calibration-performed'),
    ).called(1);
  });

  test('does not track a calibration that failed', () async {
    when(
      voip.performEchoCancellationCalibration(),
    ).thenAnswer((_) async => throw Exception('failed'));

    await expectLater(
      PerformEchoCancellationCalibrationUseCase()(),
      throwsException,
    );

    verifyNever(metrics.track(any));
  });
}
