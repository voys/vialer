import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/domain/usecases/metrics/track_login.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockMetricsRepository metrics;
  late MockPermissionRepository permissions;

  setUp(() {
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    permissions = MockPermissionRepository();
    registerMock<PermissionRepository>(permissions);
    registerMock<ContactRepository>(MockContactRepository());
  });

  for (final (status, ignoring) in [
    (PermissionStatus.granted, true),
    (PermissionStatus.denied, false),
  ]) {
    test('tracks the login when battery optimizations are $status', () async {
      when(
        permissions.getPermissionStatus(Permission.ignoreBatteryOptimizations),
      ).thenAnswer((_) async => status);

      await TrackLoginUseCase()(
        usedTwoFactor: true,
        isLoginFromLegacyApp: false,
      );

      verify(
        metrics.track('user-logged-in', {
          'two-factor': true,
          'is-login-from-legacy-app': false,
          'is_ignoring_battery_optimizations': ignoring,
        }),
      );
    });
  }
}
