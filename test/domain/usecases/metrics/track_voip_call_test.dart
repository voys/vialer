import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/domain/usecases/metrics/track_voip_call.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';
import '../user/pigeon_host_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockMetricsRepository metrics;
  late MockConnectivityRepository connectivity;

  setUp(() {
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    connectivity = MockConnectivityRepository();
    registerMock<ConnectivityRepository>(connectivity);
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.mobile);
  });

  List<Object?> mockMobileNetwork(String generation) => mockPigeonHostApi(
    'NativeDevice.getMobileNetworkGeneration',
    reply: generation,
  );

  Future<Map<String, dynamic>> trackCall({
    Set<AudioRoute> usedRoutes = const {},
    Set<String> usedBluetoothDevices = const {},
    Call? callWithAudioStats,
  }) async {
    await TrackVoipCallUseCase()(
      direction: CallDirection.inbound,
      usedRoutes: usedRoutes,
      usedBluetoothDevices: usedBluetoothDevices,
      mos: 4.2,
      callWithAudioStats: callWithAudioStats,
      reason: 'hangup',
    );

    return verify(
          metrics.track('voip-call-ended', captureAny),
        ).captured.single
        as Map<String, dynamic>;
  }

  test('tracks how the call went', () async {
    mockMobileNetwork('4G');

    final properties = await trackCall(
      usedRoutes: {AudioRoute.phone, AudioRoute.bluetooth},
      usedBluetoothDevices: {'Car', 'Headset'},
    );

    expect(properties, {
      'direction': 'inbound',
      'bluetooth-used': true,
      'phone-used': true,
      'speaker-used': false,
      'connection': 'ConnectivityType.mobile',
      'mobile-data-connectivity-type': '4G',
      'bluetooth-device-last': 'Headset',
      'bluetooth-device-count': 2,
      'bluetooth-device-list': 'Car,Headset',
      'reason': 'hangup',
      'mos': 4.2,
      'connection-quality': null,
      'incoming-connection-quality': null,
      'outgoing-connection-quality': null,
      'sustained-connection-quality': null,
      'incoming-loss-rate': null,
      'incoming-late-rate': null,
      'outgoing-loss-rate': null,
      'round-trip-delay': null,
    });
  });

  test('tracks the connection quality and audio stats', () async {
    mockMobileNetwork('4G');
    final call = TestFactory.withSustainedQuality(
      TestFactory.voipCall(
        audioStats: const AudioStats(
          incomingLossRate: 12,
          incomingLateRate: 1,
          outgoingLossRate: 2,
          roundTripDelay: 0.1,
        ),
      ),
      ConnectionQuality.poor,
    );

    final properties = await trackCall(callWithAudioStats: call);

    expect(properties, containsPair('mos', 4.2));
    for (final MapEntry(:key, :value) in {
      'connection-quality': 'poor',
      'incoming-connection-quality': 'poor',
      'outgoing-connection-quality': 'good',
      'sustained-connection-quality': 'poor',
      'incoming-loss-rate': 12.0,
      'incoming-late-rate': 1.0,
      'outgoing-loss-rate': 2.0,
      'round-trip-delay': 0.1,
    }.entries) {
      expect(properties, containsPair(key, value));
    }
  });

  test('leaves out bluetooth details when none was used', () async {
    mockMobileNetwork('4G');

    final properties = await trackCall();

    expect(properties['bluetooth-device-last'], isNull);
    expect(properties['bluetooth-device-count'], 0);
    expect(properties['bluetooth-device-list'], '');
  });

  test('tracks the generation of the mobile network', () async {
    mockMobileNetwork('5G');

    final properties = await trackCall();

    expect(properties['mobile-data-connectivity-type'], '5G');
  });

  for (final type in [ConnectivityType.wifi, ConnectivityType.none]) {
    test('tracks no mobile network when connected to ${type.name}', () async {
      final asked = mockMobileNetwork('4G');
      when(connectivity.currentType).thenAnswer((_) async => type);

      final properties = await trackCall();

      expect(properties['mobile-data-connectivity-type'], isNull);
      expect(asked, isEmpty);
    });
  }
}
