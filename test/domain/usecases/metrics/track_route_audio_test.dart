import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/metrics/track_route_audio.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockMetricsRepository metrics;

  setUp(() {
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
  });

  test('tracks routing to the phone', () {
    TrackRouteAudioUseCase()(route: AudioRoute.phone);

    verify(metrics.track('route-audio-phone'));
    verifyNoMoreInteractions(metrics);
  });

  test('tracks routing to the speaker', () {
    TrackRouteAudioUseCase()(route: AudioRoute.speaker);

    verify(metrics.track('route-audio-speaker'));
  });

  test('tracks routing to a bluetooth device by name', () {
    TrackRouteAudioUseCase()(
      route: AudioRoute.bluetooth,
      bluetoothDevice: 'Headset',
    );

    verify(metrics.track('route-audio-bluetooth', {'device': 'Headset'}));
  });

  test('tracks routing to an unnamed bluetooth device', () {
    TrackRouteAudioUseCase()(route: AudioRoute.bluetooth);

    verify(metrics.track('route-audio-bluetooth'));
  });
}
