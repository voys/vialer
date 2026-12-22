import 'package:flutter_test/flutter_test.dart';
import 'package:segment_analytics/event.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';

import '../../../test_factory.dart';

class _RecordingMetricsRepository extends MetricsRepository {
  final tracked = <(String, Map<String, dynamic>?)>[];

  @override
  Future<void> initialize(String? key) async {}

  @override
  Future<void> identify(User user, [Map<String, dynamic>? properties]) async {}

  @override
  void track(String eventName, [Map<String, dynamic>? properties]) =>
      tracked.add((eventName, properties));
}

void main() {
  group('trackSettingChange', () {
    late _RecordingMetricsRepository metrics;

    setUp(() => metrics = _RecordingMetricsRepository());

    test('tracks the setting as a param cased event', () {
      metrics.trackSettingChange(AppSetting.showClientCalls, 'true');

      expect(metrics.tracked.single.$1, 'show-client-calls');
    });

    test('tracks the value of a non-boolean setting', () {
      metrics.trackSettingChange(CallSetting.availabilityStatus, 'offline');

      final (event, properties) = metrics.tracked.single;
      expect(event, 'availability-status');
      expect(properties, {'value': 'offline'});
    });

    for (final setting in [
      CallSetting.mobileNumber,
      CallSetting.outgoingNumber,
    ]) {
      test('tracks ${setting.name} without its personal value', () {
        metrics.trackSettingChange(setting, TestFactory.mobileNumber);

        expect(metrics.tracked.single.$2, isEmpty);
      });
    }

    test('does not track the destination', () {
      metrics.trackSettingChange(CallSetting.destination, '123');

      expect(metrics.tracked, isEmpty);
    });
  });

  group(ConsoleLoggingMetricsRepository, () {
    final metrics = ConsoleLoggingMetricsRepository();

    test('accepts param cased events', () {
      expect(
        () => metrics.track('call-initiated', {'via': 'dialer'}),
        returnsNormally,
      );
    });

    test('asserts that events are param cased', () {
      expect(
        () => metrics.track('callInitiated'),
        throwsA(isA<AssertionError>()),
      );
    });

    test('asserts that properties fit in 1000 characters', () {
      expect(
        () => metrics.track('call-initiated', {'long': 'a' * 1001}),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => metrics.track('call-initiated', {'long': 'a' * 1000}),
        returnsNormally,
      );
    });

    test('asserts that identify properties fit in 1000 characters', () {
      expect(
        () => metrics.identify(TestFactory.user(), {'long': 'a' * 1001}),
        throwsA(isA<AssertionError>()),
      );
    });

    test('initializes without a key', () {
      expect(metrics.initialize(null), completes);
    });
  });

  test('$AnonymizeContext leaves out what identifies the device', () async {
    final event = TrackEvent('call-initiated')
      ..context = Context(
        ContextApp('', '', '', ''),
        ContextDevice(
          'Google',
          'Pixel',
          'Pixel',
          'android',
          id: 'device-id',
          advertisingId: 'advertising-id',
          token: 'token',
        ),
        ContextLibrary('', ''),
        'nl',
        ContextNetwork(true, false, false),
        ContextOS('Android', '16'),
        ContextScreen(0, 0),
        'Europe/Amsterdam',
        UserTraits(),
      );

    final anonymized = await AnonymizeContext().execute(event);

    final context = anonymized.context!.toJson();
    expect(context, containsPair('ip', '0.0.0.0'));
    expect(context['device'], {
      'id': '',
      'advertisingId': '',
      'token': '',
      'manufacturer': 'Google',
      'model': 'Pixel',
      'name': 'Pixel',
      'type': 'android',
    });
  });
}
