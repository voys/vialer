import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/calling/call_through/call_through.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/legacy/memory_storage_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/data/repositories/user/info/build_info_repository.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/domain/usecases/calling/voip/register_to_middleware.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

/// The mocked repositories a `CallerCubit` talks to.
class CallerDependencies {
  final voip = MockVoipRepository();
  final metrics = MockMetricsRepository();
  final connectivity = MockConnectivityRepository();
  final permissions = MockPermissionRepository();
  final callThrough = MockCallThroughRepository();
  final memoryStorage = MockMemoryStorageRepository();
  final events = StreamController<Event>.broadcast();

  /// Registers every repository a `CallerCubit` needs, granting all
  /// permissions and being online unless stubbed otherwise. Storage must be
  /// registered separately.
  void register() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Asked when tracking a finished VoIP call.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('connection_network_type'),
          (_) async => 'wifi',
        );

    registerMock<VoipRepository>(voip);
    registerMock<MetricsRepository>(metrics);
    registerMock<ConnectivityRepository>(connectivity);
    registerMock<PermissionRepository>(permissions);
    registerMock<CallThroughRepository>(callThrough);
    registerMock<MemoryStorageRepository>(memoryStorage);
    registerMock<EnvRepository>(MockEnvRepository());
    registerMock<ContactRepository>(MockContactRepository());
    registerMock<BuildInfoRepository>(MockBuildInfoRepository());
    registerMock<RegisterToMiddlewareUseCase>(
      MockRegisterToMiddlewareUseCase(),
    );

    when(voip.events).thenAnswer((_) => events.stream);
    when(
      voip.sessionState,
    ).thenAnswer((_) async => TestFactory.idleCallSessionState());
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.wifi);
    when(
      permissions.getPermissionStatus(any),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(
      permissions.requestPermission(any),
    ).thenAnswer((_) async => PermissionStatus.granted);
  }
}
