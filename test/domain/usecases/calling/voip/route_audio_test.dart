import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/calling/voip/route_audio.dart';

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

  for (final route in [
    AudioRoute.phone,
    AudioRoute.speaker,
    AudioRoute.bluetooth,
  ]) {
    test('routes audio to $route', () async {
      await RouteAudioUseCase()(route: route);

      verify(voip.routeAudio(route)).called(1);
    });
  }

  test('tracks routing to the speaker', () async {
    await RouteAudioUseCase()(route: AudioRoute.speaker);

    verify(metrics.track('route-audio-speaker')).called(1);
  });

  test('tracks routing to the phone', () async {
    await RouteAudioUseCase()(route: AudioRoute.phone);

    verify(metrics.track('route-audio-phone')).called(1);
    verifyNoMoreInteractions(metrics);
  });

  test('tracks routing to bluetooth without a device', () async {
    await RouteAudioUseCase()(route: AudioRoute.bluetooth);

    verify(metrics.track('route-audio-bluetooth')).called(1);
  });
}
