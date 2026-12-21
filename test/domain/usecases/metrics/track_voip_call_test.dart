import 'package:flutter/services.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockMetricsRepository metrics;

  setUp(() {
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    final connectivity = MockConnectivityRepository();
    registerMock<ConnectivityRepository>(connectivity);
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.mobile);
  });

  void respondWithNetworkStatus(String status) {
    const channel = MethodChannel('connection_network_type');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => status);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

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
    respondWithNetworkStatus('mobile4G');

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
      'sustained-incoming-connection-quality': null,
      'incoming-loss-rate': null,
      'incoming-late-rate': null,
      'outgoing-loss-rate': null,
      'round-trip-delay': null,
    });
  });

  test('tracks the connection quality and audio stats', () async {
    respondWithNetworkStatus('mobile4G');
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
      'sustained-incoming-connection-quality': 'poor',
      'incoming-loss-rate': 12.0,
      'incoming-late-rate': 1.0,
      'outgoing-loss-rate': 2.0,
      'round-trip-delay': 0.1,
    }.entries) {
      expect(properties, containsPair(key, value));
    }
  });

  test('leaves out bluetooth details when none was used', () async {
    respondWithNetworkStatus('mobile4G');

    final properties = await trackCall();

    expect(properties['bluetooth-device-last'], isNull);
    expect(properties['bluetooth-device-count'], 0);
    expect(properties['bluetooth-device-list'], '');
  });

  for (final (status, tracked) in [
    ('mobile2G', '2G'),
    ('mobile3G', '3G'),
    ('mobile5G', '5G'),
    ('mobileOther', 'other'),
    ('wifi', null),
    ('unreach', null),
  ]) {
    test('tracks a $status network as $tracked', () async {
      respondWithNetworkStatus(status);

      final properties = await trackCall();

      expect(properties['mobile-data-connectivity-type'], tracked);
    });
  }
}
