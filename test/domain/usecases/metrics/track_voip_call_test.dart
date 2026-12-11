import 'package:flutter/services.dart';
import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/domain/usecases/metrics/track_voip_call.dart';

import '../../../mocks.dart';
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
  }) async {
    await TrackVoipCallUseCase()(
      direction: CallDirection.inbound,
      usedRoutes: usedRoutes,
      usedBluetoothDevices: usedBluetoothDevices,
      mos: 4.2,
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
    });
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
