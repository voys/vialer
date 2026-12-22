import 'package:dartx/dartx.dart';
import 'package:flutter_phone_lib/flutter_phone_lib.dart';

import '../../../../../data/repositories/metrics/metrics.dart';
import '../../../../dependency_locator.dart';
import '../../../data/models/user/connectivity/connectivity_type.dart';
import '../../../data/repositories/user/connectivity/connectivity.dart';
import '../../../presentation/util/pigeon.dart';
import '../use_case.dart';

class TrackVoipCallUseCase extends UseCase {
  final _metricsRepository = dependencyLocator<MetricsRepository>();
  final _connectivityRepository = dependencyLocator<ConnectivityRepository>();

  Future<void> call({
    required CallDirection direction,
    required Set<AudioRoute> usedRoutes,
    required Set<String> usedBluetoothDevices,
    required double mos,
    required Call? callWithAudioStats,
    String? reason,
  }) async {
    final connectivityType = await _connectivityRepository.currentType;
    final mobileNetworkGeneration = connectivityType == ConnectivityType.mobile
        ? await NativeDevice().getMobileNetworkGeneration()
        : null;

    _metricsRepository.track('voip-call-ended', {
      'direction': direction.toTrackString(),
      'bluetooth-used': usedRoutes.contains(AudioRoute.bluetooth),
      'phone-used': usedRoutes.contains(AudioRoute.phone),
      'speaker-used': usedRoutes.contains(AudioRoute.speaker),
      'connection': connectivityType.toString(),
      'mobile-data-connectivity-type': mobileNetworkGeneration,
      'bluetooth-device-last': usedBluetoothDevices.lastOrNull,
      'bluetooth-device-count': usedBluetoothDevices.length,
      'bluetooth-device-list': usedBluetoothDevices.join(','),
      'reason': reason,
      'mos': mos,
      ...callWithAudioStats.toQualityTrackMap(),
    });
  }
}

extension CallDirectionForMetrics on CallDirection {
  String toTrackString() =>
      this == CallDirection.inbound ? 'inbound' : 'outbound';
}

extension CallQualityForMetrics on Call? {
  /// Null values when there is no call or it has no audio stats yet.
  Map<String, Object?> toQualityTrackMap() {
    final call = this;
    final stats = call?.audioStats;

    return {
      'connection-quality': call?.connectionQuality.name,
      'incoming-connection-quality': call?.incomingConnectionQuality.name,
      'outgoing-connection-quality': call?.outgoingConnectionQuality.name,
      'sustained-connection-quality': call?.sustainedConnectionQuality.name,
      'incoming-loss-rate': stats?.incomingLossRate,
      'incoming-late-rate': stats?.incomingLateRate,
      'outgoing-loss-rate': stats?.outgoingLossRate,
      'round-trip-delay': stats?.roundTripDelay,
    };
  }
}
