import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/relations/availability/availability_status_repository.dart';
import 'package:vialer/data/repositories/remote_logging/logging.dart';
import 'package:vialer/data/repositories/user/info/build_info_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/calling/voip/register_to_middleware.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

/// Registers mocks for everything `ChangeSettingUseCase` and its setting
/// listeners resolve, apart from storage. Register a mock afterwards to
/// control one of them.
void registerChangeSettingDependencies() {
  if (!dependencyLocator.isRegistered<EventBus>()) registerEventBus();

  registerMock<AuthRepository>(MockAuthRepository());
  registerMock<BuildInfoRepository>(MockBuildInfoRepository());
  registerMock<DestinationRepository>(MockDestinationRepository());
  registerMock<EnvRepository>(MockEnvRepository());
  registerMock<LoggingRepository>(MockLoggingRepository());
  registerMock<MetricsRepository>(MockMetricsRepository());
  registerMock<RegisterToMiddlewareUseCase>(MockRegisterToMiddlewareUseCase());
  registerMock<Resgate>(MockResgate());
  registerMock<UserAvailabilityStatusRepository>(
    MockUserAvailabilityStatusRepository(),
  );
  registerMock<VoipRepository>(MockVoipRepository());
}
