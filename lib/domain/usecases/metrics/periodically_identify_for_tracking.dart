import '../../../data/repositories/legacy/storage.dart';
import '../../../data/repositories/metrics/metrics.dart';
import '../../../dependency_locator.dart';
import '../use_case.dart';
import '../user/get_stored_user.dart';
import 'identify_for_tracking.dart';

class PeriodicallyIdentifyForTracking extends UseCase {
  final _storageRepository = dependencyLocator<StorageRepository>();
  final _metricsRepository = dependencyLocator<MetricsRepository>();
  final _identifyForMetrics = IdentifyForTrackingUseCase();
  final _getUser = GetStoredUserUseCase();

  Future<void> call() async {
    final lastIdentifyTime = _storageRepository.lastPeriodicIdentifyTime;

    // We don't want to do anything if there's no logged in user yet.
    if (_getUser() == null) return;

    // The user can be missing even if we identified recently, as Segment's
    // current SDK doesn't read the user stored by the one we used before.
    if (lastIdentifyTime.isReadyForTracking ||
        !await _metricsRepository.isIdentified) {
      _storageRepository.lastPeriodicIdentifyTime = DateTime.now();
      return _identifyForMetrics();
    }
  }
}

extension on DateTime? {
  /// The minimum period between when we automatically identify for metrics,
  /// this does not mean there can't be other identify calls if other actions
  /// occur that would trigger it.
  static const _minPeriod = Duration(days: 1);

  bool get isReadyForTracking =>
      this?.isBefore(DateTime.now().subtract(_minPeriod)) ?? true;
}
