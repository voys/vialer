import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/domain/usecases/onboarding/request_permission.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockPermissionRepository permissions;
  late MockEnvRepository env;

  setUp(() {
    permissions = MockPermissionRepository();
    registerMock<PermissionRepository>(permissions);
    env = MockEnvRepository();
    registerMock<EnvRepository>(env);
  });

  test('requests the permission', () async {
    when(
      permissions.requestPermission(Permission.microphone),
    ).thenAnswer((_) async => PermissionStatus.denied);

    expect(
      await RequestPermissionUseCase()(permission: Permission.microphone),
      PermissionStatus.denied,
    );
  });

  test('pretends it was granted during integration tests', () async {
    when(env.inTest).thenReturn(true);

    expect(
      await RequestPermissionUseCase()(
        permission: Permission.ignoreBatteryOptimizations,
      ),
      PermissionStatus.granted,
    );
    verifyZeroInteractions(permissions);
  });
}
