import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/feedback/call_problem.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/domain/usecases/calling/voip/rate_voip_call.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockMetricsRepository metrics;
  late MockConnectivityRepository connectivity;

  setUp(() {
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    connectivity = MockConnectivityRepository();
    registerMock<ConnectivityRepository>(connectivity);
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.wifi);
  });

  Map<String, dynamic> trackedProperties() =>
      verify(
            metrics.track('voip-call-rated', captureAny),
          ).captured.single
          as Map<String, dynamic>;

  test('tracks the rating with the call, routes and problems', () async {
    await RateVoipCallUseCase()(
      feedback: const CallFeedbackResult(
        rating: 2,
        problem: CallProblem.audioProblem,
        audioProblems: [CallAudioProblem.echo, CallAudioProblem.jitter],
      ),
      call: TestFactory.voipCall(
        direction: CallDirection.inbound,
        duration: 125,
      ),
      usedRoutes: {AudioRoute.bluetooth, AudioRoute.phone},
      mos: 3.5,
      callWithAudioStats: TestFactory.withSustainedQuality(
        TestFactory.voipCall(
          audioStats: const AudioStats(
            incomingLossRate: 12,
            incomingLateRate: 1,
            outgoingLossRate: 2,
            roundTripDelay: 0.1,
          ),
        ),
        ConnectionQuality.poor,
      ),
    );

    expect(trackedProperties(), {
      'rating': 2,
      'mos': 3.5,
      'connection-quality': 'poor',
      'incoming-connection-quality': 'poor',
      'outgoing-connection-quality': 'good',
      'sustained-incoming-connection-quality': 'poor',
      'incoming-loss-rate': 12.0,
      'incoming-late-rate': 1.0,
      'outgoing-loss-rate': 2.0,
      'round-trip-delay': 0.1,
      'duration': 125,
      'direction': 'inbound',
      'bluetooth-used': true,
      'phone-used': true,
      'speaker-used': false,
      'audio-routes': 'phone|bluetooth',
      'connection': 'ConnectivityType.wifi',
      'problem': 'audioProblem',
      'jitter': true,
      'echo': true,
      'crackling': false,
      'robotic': false,
      'tooQuiet': false,
      'tooLoud': false,
    });
  });

  test('tracks a good rating without any problems', () async {
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.mobile);

    await RateVoipCallUseCase()(
      feedback: const CallFeedbackResult(
        rating: 5,
        problem: null,
        audioProblems: null,
      ),
      call: TestFactory.voipCall(),
      usedRoutes: {},
      mos: 4.4,
      callWithAudioStats: null,
    );

    final properties = trackedProperties();
    expect(properties['direction'], 'outbound');
    expect(properties['problem'], false);
    expect(properties['audio-routes'], '');
    expect(properties['connection'], 'ConnectivityType.mobile');
    for (final problem in CallAudioProblem.values) {
      expect(properties[problem.toShortString()], false);
    }
  });

  test('lists every used audio route in a fixed order', () async {
    await RateVoipCallUseCase()(
      feedback: CallFeedbackResult.fresh(),
      call: TestFactory.voipCall(),
      usedRoutes: {AudioRoute.bluetooth, AudioRoute.speaker, AudioRoute.phone},
      mos: 1,
      callWithAudioStats: null,
    );

    final properties = trackedProperties();
    expect(properties['audio-routes'], 'phone|speaker|bluetooth');
    expect(properties['speaker-used'], true);
  });

  group('toShortStringMap', () {
    test('marks only the problems in the list as true', () {
      expect([CallAudioProblem.robotic].toShortStringMap(), {
        'jitter': false,
        'echo': false,
        'crackling': false,
        'robotic': true,
        'tooQuiet': false,
        'tooLoud': false,
      });
    });
  });

  group('toBoolMap', () {
    test('maps every audio problem to the default value', () {
      expect(
        CallAudioProblem.values.toBoolMap(defaultValue: true),
        {for (final problem in CallAudioProblem.values) problem: true},
      );
    });
  });
}
