import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/business_availability/business_availability_repository.dart';
import 'package:vialer/data/repositories/business_insights/feature_announcements/feature_announcements_repository.dart';
import 'package:vialer/data/repositories/call_records/client/client_calls.dart';
import 'package:vialer/data/repositories/call_records/personal/recent_call_repository.dart';
import 'package:vialer/data/repositories/calling/call_through/call_through.dart';
import 'package:vialer/data/repositories/calling/outgoing_number/outgoing_numbers.dart';
import 'package:vialer/data/repositories/calling/voip/app_account_repository.dart';
import 'package:vialer/data/repositories/calling/voip/client_voip_config_repository.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/clipboard/clipboard_repository.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/colltacts/shared_contacts/shared_contacts_repository.dart';
import 'package:vialer/data/repositories/env.dart';
import 'package:vialer/data/repositories/error_tracking/error_tracking_repository.dart';
import 'package:vialer/data/repositories/legacy/memory_storage_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/onboarding/country_repository.dart';
import 'package:vialer/data/repositories/opening_hours_basic/opening_hours_repository.dart';
import 'package:vialer/data/repositories/phone_numbers/phone_number_repository.dart';
import 'package:vialer/data/repositories/relations/availability/availability_status_repository.dart';
import 'package:vialer/data/repositories/relations/colleagues/colleagues_repository.dart';
import 'package:vialer/data/repositories/remote_logging/logging.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/data/repositories/user/details/user_details.dart';
import 'package:vialer/data/repositories/user/info/build_info_repository.dart';
import 'package:vialer/data/repositories/user/info/operating_system_info_repository.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/data/repositories/voicemail/voicemail_account_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/domain/usecases/authentication/validate_email.dart';
import 'package:vialer/domain/usecases/authentication/validate_password.dart';
import 'package:vialer/domain/usecases/calling/call_through/normalize_phone_number.dart';
import 'package:vialer/domain/usecases/calling/voip/prepare_voip_preferences.dart';
import 'package:vialer/domain/usecases/calling/voip/register_to_middleware.dart';
import 'package:vialer/presentation/features/onboarding/controllers/cubit.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';
import 'package:vialer/presentation/shared/controllers/connectivity_checker/cubit.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';
import '../../../utils/widget_test_wrapper.dart';
import 'helpers.mocks.dart';

export 'helpers.mocks.dart';

/// Registers what logging in and the onboarding steps need: real storage and
/// validation, and nice mocks for every repository a user refresh touches.
/// Stub them via `dependencyLocator<T>() as MockT`.
@GenerateNiceMocks([MockSpec<CallerCubit>()])
Future<StorageRepository> registerOnboardingDependencies() async {
  final storage = await registerInMemoryStorage();
  registerEventBus();
  registerMock<ValidateEmail>(ValidateEmail());
  registerMock<ValidatePassword>(ValidatePassword());
  registerMock<AppAccountRepository>(MockAppAccountRepository());
  registerMock<AuthRepository>(MockAuthRepository());
  registerMock<BusinessAvailabilityRepository>(
    MockBusinessAvailabilityRepository(),
  );
  final voipConfig = registerMock<ClientVoipConfigRepository>(
    MockClientVoipConfigRepository(),
  );
  when(
    voipConfig.get(),
  ).thenAnswer((_) async => TestFactory.clientVoipConfig());
  registerMock<ContactRepository>(MockContactRepository());
  registerMock<DestinationRepository>(MockDestinationRepository());
  registerMock<EnvRepository>(MockEnvRepository());
  registerMock<ErrorTrackingRepository>(MockErrorTrackingRepository());
  registerMock<FeatureAnnouncementsRepository>(
    MockFeatureAnnouncementsRepository(),
  );
  registerMock<LoggingRepository>(MockLoggingRepository());
  registerMock<MetricsRepository>(MockMetricsRepository());
  registerMock<OpeningHoursRepository>(MockOpeningHoursRepository());
  registerMock<OutgoingNumbersRepository>(MockOutgoingNumbersRepository());
  final permissions = MockPermissionRepository();
  registerMock<PermissionRepository>(permissions);
  when(
    permissions.getPermissionStatus(any),
  ).thenAnswer((_) async => PermissionStatus.granted);
  registerMock<UserDetailsRepository>(MockUserDetailsRepository());
  registerMock<UserPermissionsRepository>(MockUserPermissionsRepository());
  registerMock<VoicemailAccountsRepository>(MockVoicemailAccountsRepository());
  registerMock<VoipRepository>(MockVoipRepository());
  registerMock<Resgate>(MockResgate());
  registerMock<RegisterToMiddlewareUseCase>(MockRegisterToMiddlewareUseCase());
  registerMock<UserAvailabilityStatusRepository>(
    MockUserAvailabilityStatusRepository(),
  );
  registerMock<BuildInfoRepository>(MockBuildInfoRepository());
  registerMock<CallThroughRepository>(MockCallThroughRepository());
  registerMock<ClientCallsRepository>(MockClientCallsRepository());
  registerMock<ClipboardRepository>(MockClipboardRepository());
  registerMock<ColleaguesRepository>(MockColleaguesRepository());
  final connectivity = MockConnectivityRepository();
  registerMock<ConnectivityRepository>(connectivity);
  when(
    connectivity.currentType,
  ).thenAnswer((_) async => ConnectivityType.wifi);
  when(connectivity.statusStream).thenAnswer((_) => const Stream.empty());
  registerMock<CountryRepository>(MockCountryRepository());
  registerMock<MemoryStorageRepository>(MockMemoryStorageRepository());
  registerMock<OperatingSystemInfoRepository>(
    MockOperatingSystemInfoRepository(),
  );
  registerMock<PhoneNumberRepository>(MockPhoneNumberRepository());
  registerMock<RecentCallRepository>(MockRecentCallRepository());
  registerMock<SharedContactsRepository>(MockSharedContactsRepository());
  registerMock<PrepareVoipPreferences>(MockPrepareVoipPreferences());
  registerMock<NormalizePhoneNumber>(MockNormalizePhoneNumber());
  return storage;
}

extension OnboardingWidgetTesting on WidgetTester {
  /// Pumps an onboarding [page] the way [OnboardingPage] provides it, with
  /// onboarding currently at [step]. Returns the onboarding cubit to inspect
  /// or drive the steps.
  Future<OnboardingCubit> pumpOnboardingStep(
    Widget page, {
    required OnboardingStep step,
    String? email,
    String? password,
    CallerCubit? caller,
  }) async {
    final onboarding = OnboardingCubit(caller ?? MockCallerCubit());
    addTearDown(onboarding.close);
    await pump();
    if (step != OnboardingStep.login) {
      if (!onboarding.state.allSteps.contains(step)) onboarding.addStep(step);
      while (onboarding.state.currentStep != step) {
        onboarding.forward(email: email, password: password);
      }
    }

    await pumpLocalizedWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: onboarding),
          BlocProvider(create: (_) => ConnectivityCheckerCubit()),
        ],
        child: Provider<EdgeInsets>.value(
          value: const EdgeInsets.all(24),
          child: page,
        ),
      ),
    );
    return onboarding;
  }
}
