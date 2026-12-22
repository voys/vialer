import 'dart:async';
import 'dart:developer';

import 'package:injectable/injectable.dart';
import 'package:logging/logging.dart';
import 'package:meta/meta.dart';
import 'package:recase/recase.dart';
import 'package:segment_analytics/analytics.dart';
import 'package:segment_analytics/client.dart';
import 'package:segment_analytics/event.dart';
import 'package:segment_analytics/plugin.dart';
import 'package:segment_analytics/state.dart';
import 'package:vialer/dependency_locator.dart';

import '../../models/user/settings/call_setting.dart';
import '../../models/user/settings/settings.dart';
import '../../models/user/user.dart';

abstract class MetricsRepository {
  Future<void> initialize(String? key);

  /// Whether events are already linked to a user.
  Future<bool> get isIdentified;

  Future<void> identify(
    User user, [
    Map<String, dynamic>? properties,
  ]);

  void track(
    String eventName, [
    Map<String, dynamic>? properties,
  ]);

  void trackSettingChange<T extends Object>(
    SettingKey<T> key,
    String value,
  ) {
    if (!key.shouldTrack) return;

    track(
      key.toMetricKey(),
      key.toMetricProperties(value),
    );
  }
}

/// Used in debug environments to just log events to the console for debugging
/// purposes.
@Singleton(as: MetricsRepository)
@debug
class ConsoleLoggingMetricsRepository extends MetricsRepository {
  @override
  Future<void> initialize(String? key) async {
    _log('Console logging metrics have been initialized');

    if (key != null && key.isNotEmpty) {
      _log(
        'Key provided but will be ignored as events are only console logged.',
        level: Level.WARNING,
      );
    }
  }

  @override
  Future<bool> get isIdentified async => true;

  @override
  Future<void> identify(
    User user, [
    Map<String, dynamic>? properties,
  ]) async {
    _assertPropertiesDoNotExceed1000Characters(properties ?? {});
    _log('Identified [${user.uuid}]: $properties');
  }

  @override
  void track(
    String eventName, [
    Map<String, dynamic>? properties,
  ]) {
    assert(
      eventName == eventName.paramCase,
      'Event name $eventName not in param-casing.',
    );
    _assertPropertiesDoNotExceed1000Characters(properties ?? {});

    return _log('[$eventName]: $properties');
  }

  /// Our metrics provider truncates any properties with more than 1000
  /// characters, we'll add some asserts here so we know that we aren't having
  /// properties unknowingly truncated.
  void _assertPropertiesDoNotExceed1000Characters(
    Map<String, dynamic> properties,
  ) => properties.forEach((key, property) {
    assert(
      property.toString().length <= 1000,
      'Metrics property [$key] is greater than'
      ' 1000 characters and will therefore be truncated.',
    );
  });

  void _log(String message, {Level? level}) {
    // Using log() rather than Logger as this provides nice formatting
    // for the console.
    log(
      message,
      name: 'Metrics',
      level: level?.value ?? 0,
    );
  }
}

@Singleton(as: MetricsRepository)
@noDebug
class SegmentMetricsRepository extends MetricsRepository {
  Analytics? _analytics;

  @override
  Future<void> initialize(String? key) async {
    assert(
      key != null && key.isNotEmpty,
      'Unable to initialize Segment without a valid key.',
    );

    _analytics ??= createClient(Configuration(key ?? ''))
      ..addPlugin(AnonymizeContext());
  }

  @override
  Future<bool> get isIdentified async =>
      (await _analytics?.state.userInfo.state)?.userId != null;

  @override
  Future<void> identify(
    User user, [
    Map<String, dynamic>? properties,
  ]) async {
    await _analytics?.identify(
      userId: user.uuid,
      userTraits: UserTraits(custom: properties),
    );
    // Uploaded ahead of the events that follow, so Amplitude has the user
    // properties before it processes them.
    unawaited(_analytics?.flush());
  }

  @override
  Future<void> track(
    String eventName, [
    Map<String, dynamic>? properties,
  ]) async {
    assert(eventName == eventName.paramCase, 'Event name not in param-casing.');

    unawaited(_analytics?.track(eventName, properties: properties));
  }
}

/// Leaves out what could identify the device from every event.
@visibleForTesting
class AnonymizeContext extends PlatformPlugin {
  AnonymizeContext() : super(PluginType.enrichment);

  @override
  Future<RawEvent> execute(RawEvent event) async {
    event.context?.custom['ip'] = '0.0.0.0';
    // Null instead of empty: Segment only falls back to the anonymous id when
    // the device id is missing, and Amplitude rejects events without any id.
    event.context?.device
      ?..id = null
      ..advertisingId = null
      ..token = null;
    return event;
  }
}

extension _SettingMetrics<T extends Object> on SettingKey<T> {
  /// Whether or not the content of this setting is PII (Personally Identifiable
  /// Information). This will determine whether or not this setting should
  /// be stored off this device.
  ///
  /// Setting this to `true` still results in an event to be tracked but not the
  /// data stored within.
  bool get isPii =>
      this is CallSetting<T> &&
      const [
        CallSetting.outgoingNumber,
        CallSetting.mobileNumber,
        CallSetting.destination,
      ].contains(this as CallSetting<T>);

  /// Whether changing this setting should result in an event being sent
  /// to metrics.
  ///
  /// This should usually only be set
  /// to `false` if it is being tracked elsewhere.
  // Put keys in the array that should NOT be tracked.
  bool get shouldTrack =>
      this is! CallSetting<T> ||
      !const [CallSetting.destination].contains(this as CallSetting<T>);

  String toMetricKey() => ReCase(name).paramCase;

  /// The setting formatted as properties to submit to metrics.
  Map<String, String> toMetricProperties(String value) {
    if (isPii) {
      return const {};
    }

    final key = value is bool ? 'enabled' : 'value';
    return {key: value};
  }
}
