import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/domain/usecases/calling/voip/route_audio_to_bluetooth_device.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockVoipRepository voip;
  late MockMetricsRepository metrics;
  late BluetoothAudioRoute route;

  setUp(() {
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    route = TestFactory.bluetoothAudioRoute();
  });

  test('routes audio to the given bluetooth device', () async {
    await RouteAudioToBluetoothDeviceUseCase()(route: route);

    verify(voip.routeAudioToBluetoothDevice(route)).called(1);
    verifyNever(voip.routeAudio(any));
  });

  test('tracks the identifier of the bluetooth device', () async {
    await RouteAudioToBluetoothDeviceUseCase()(route: route);

    verify(
      metrics.track('route-audio-bluetooth', {'device': route.identifier}),
    ).called(1);
  });
}
