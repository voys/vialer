import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/API/business_availability/business_availability_service.dart';
import 'package:vialer/data/API/business_insights/feature_announcements/feature_announcements_service.dart';
import 'package:vialer/data/API/colltacts/shared_contacts/shared_contacts_service.dart';
import 'package:vialer/data/API/opening_hours_basic/opening_hours_service.dart';
import 'package:vialer/data/API/opening_hours_basic/phone_number_service.dart';
import 'package:vialer/data/API/relations/availability/availability_status_service.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/API/voipgrid/voipgrid_service.dart';
import 'package:vialer/data/models/colltacts/contact.dart';
import 'package:vialer/data/models/colltacts/contact_populator.dart';
import 'package:vialer/data/models/colltacts/shared_contacts/shared_contact.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/relations/events/colleague_list_did_change.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/models/voipgrid/voipgrid_api_resource_collector.dart';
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
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/data/repositories/voicemail/voicemail_account_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart'
    hide Permission;
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/domain/usecases/authentication/request_new_password.dart';
import 'package:vialer/domain/usecases/call_records/client/get_recent_client_calls.dart';
import 'package:vialer/domain/usecases/calling/call_through/normalize_phone_number.dart';
import 'package:vialer/domain/usecases/calling/voip/prepare_voip_preferences.dart';
import 'package:vialer/domain/usecases/calling/voip/register_to_middleware.dart';
import 'package:vialer/domain/usecases/colltacts/shared_contacts/get_shared_contacts.dart';
import 'package:vialer/domain/usecases/user/refresh/refresh_user.dart';
import 'package:vialer/presentation/features/colltacts/controllers/colleagues/cubit.dart';
import 'package:vialer/presentation/features/colltacts/controllers/contacts/cubit.dart';
import 'package:vialer/presentation/features/colltacts/controllers/shared_contacts/cubit.dart';
import 'package:vialer/presentation/features/onboarding/controllers/mobile_number/country_field/cubit.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

/// Registers a nice mock for every injectable the colltacts and recents
/// features reach, so cubits that build long chains of use cases can be
/// constructed. Storage, settings and the event bus are real.
///
/// Fetch a mock to stub it with `dependencyLocator<T>() as MockT`.
Future<EventBus> registerFeatureDependencies({User? user}) async {
  await registerInMemoryStorage(user: user ?? TestFactory.user());
  await dependencyLocator<SettingsRepository>().change(
    CallSetting.mobileNumber,
    TestFactory.mobileNumber,
  );
  registerMock<AppAccountRepository>(MockAppAccountRepository());
  registerMock<AuthRepository>(MockAuthRepository());
  registerMock<BuildInfoRepository>(MockBuildInfoRepository());
  registerMock<BusinessAvailabilityRepository>(
    MockBusinessAvailabilityRepository(),
  );
  registerMock<CallThroughRepository>(MockCallThroughRepository());
  registerMock<ClientCallsRepository>(MockClientCallsRepository());
  registerMock<ClientVoipConfigRepository>(MockClientVoipConfigRepository());
  registerMock<ClipboardRepository>(MockClipboardRepository());
  registerMock<ColleaguesRepository>(MockColleaguesRepository());
  registerMock<ConnectivityRepository>(MockConnectivityRepository());
  registerMock<ContactRepository>(MockContactRepository());
  registerMock<CountryRepository>(MockCountryRepository());
  registerMock<DestinationRepository>(MockDestinationRepository());
  registerMock<EnvRepository>(MockEnvRepository());
  registerMock<ErrorTrackingRepository>(MockErrorTrackingRepository());
  registerMock<FeatureAnnouncementsRepository>(
    MockFeatureAnnouncementsRepository(),
  );
  registerMock<LoggingRepository>(MockLoggingRepository());
  registerMock<MemoryStorageRepository>(MockMemoryStorageRepository());
  registerMock<MetricsRepository>(MockMetricsRepository());
  registerMock<OpeningHoursRepository>(MockOpeningHoursRepository());
  registerMock<OperatingSystemInfoRepository>(
    MockOperatingSystemInfoRepository(),
  );
  registerMock<OutgoingNumbersRepository>(MockOutgoingNumbersRepository());
  registerMock<PermissionRepository>(MockPermissionRepository());
  registerMock<PhoneNumberRepository>(MockPhoneNumberRepository());
  registerMock<RecentCallRepository>(MockRecentCallRepository());
  registerMock<SharedContactsRepository>(MockSharedContactsRepository());
  registerMock<UserAvailabilityStatusRepository>(
    MockUserAvailabilityStatusRepository(),
  );
  registerMock<UserDetailsRepository>(MockUserDetailsRepository());
  registerMock<UserPermissionsRepository>(MockUserPermissionsRepository());
  registerMock<VoicemailAccountsRepository>(MockVoicemailAccountsRepository());
  registerMock<VoipRepository>(MockVoipRepository());
  registerMock<BusinessAvailabilityService>(MockBusinessAvailabilityService());
  registerMock<FeatureAnnouncementsService>(MockFeatureAnnouncementsService());
  registerMock<OpeningHoursService>(MockOpeningHoursService());
  registerMock<PhoneNumberService>(MockPhoneNumberService());
  registerMock<Resgate>(MockResgate());
  registerMock<SharedContactsService>(MockSharedContactsService());
  registerMock<UserAvailabilityService>(MockUserAvailabilityService());
  registerMock<VoipgridService>(MockVoipgridService());
  registerMock<CallRecordContactPopulator>(MockCallRecordContactPopulator());
  registerMock<GetRecentClientCallsUseCase>(MockGetRecentClientCallsUseCase());
  registerMock<GetSharedContactsUseCase>(MockGetSharedContactsUseCase());
  registerMock<NormalizePhoneNumber>(MockNormalizePhoneNumber());
  registerMock<PrepareVoipPreferences>(MockPrepareVoipPreferences());
  registerMock<RefreshUser>(MockRefreshUser());
  registerMock<RegisterToMiddlewareUseCase>(MockRegisterToMiddlewareUseCase());
  registerMock<RequestNewPassword>(MockRequestNewPassword());
  registerMock<VoipgridApiResourceCollector>(
    MockVoipgridApiResourceCollector(),
  );
  return registerEventBus();
}

/// Records the calls it is asked to make instead of calling.
class FakeCallerCubit extends Cubit<CallerState> implements CallerCubit {
  FakeCallerCubit([super.initialState = const CanCall()]);

  final calls = <(String, CallOrigin)>[];

  @override
  Future<void> call(
    String destination, {
    required CallOrigin origin,
    bool showingConfirmPage = false,
  }) async => calls.add((destination, origin));

  @override
  void emit(CallerState state) => super.emit(state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The real colltacts cubits, fed by mocked repositories. Create after
/// [registerFeatureDependencies].
class ColltactCubits {
  ColltactCubits({
    List<Contact> contacts = const [],
    List<SharedContact> sharedContacts = const [],
    PermissionStatus contactsPermission = PermissionStatus.granted,
    bool loadContacts = true,
  }) {
    final contactRepository =
        dependencyLocator<ContactRepository>() as MockContactRepository;
    when(contactRepository.getContacts()).thenAnswer((_) async => contacts);
    when(
      (dependencyLocator<PermissionRepository>() as MockPermissionRepository)
          .getPermissionStatus(Permission.contacts),
    ).thenAnswer(
      (_) => loadContacts
          ? Future.value(contactsPermission)
          : Completer<PermissionStatus>().future,
    );
    when(
      (dependencyLocator<GetSharedContactsUseCase>()
              as MockGetSharedContactsUseCase)
          .call(
            forceSharedContactsRefresh: anyNamed('forceSharedContactsRefresh'),
          ),
    ).thenAnswer((_) async => sharedContacts);

    when(
      (dependencyLocator<CountryRepository>() as MockCountryRepository)
          .getCountries(),
    ).thenAnswer((_) async => const []);

    this.contacts = ContactsCubit(caller);
    colleagues = ColleaguesCubit(caller);
    this.sharedContacts = SharedContactsCubit(caller);
  }

  final caller = FakeCallerCubit();
  late final ContactsCubit contacts;
  late final ColleaguesCubit colleagues;
  late final SharedContactsCubit sharedContacts;

  /// Colleagues only load through the event bus.
  void loadColleagues(List<Colleague> colleagues) =>
      dependencyLocator<EventBus>().broadcast(
        ColleagueListDidChangeEvent(colleagues),
      );

  /// Provides the cubits like the app does, above a navigator so pushed
  /// pages can read them too.
  Widget provide(Widget child) => MultiBlocProvider(
    providers: [
      BlocProvider<CallerCubit>.value(value: caller),
      BlocProvider.value(value: contacts),
      BlocProvider.value(value: colleagues),
      BlocProvider.value(value: sharedContacts),
      BlocProvider(create: (_) => CountriesCubit()),
    ],
    child: Navigator(
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        builder: (_) => Scaffold(body: child),
      ),
    ),
  );

  Future<void> close() async {
    await contacts.close();
    await colleagues.close();
    await sharedContacts.close();
    await caller.close();
  }
}
