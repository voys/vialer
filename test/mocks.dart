import 'package:mockito/annotations.dart';
import 'package:shared_secure_storage/shared_secure_storage.dart';
import 'package:vialer/data/API/business_availability/business_availability_service.dart';
import 'package:vialer/data/API/business_insights/feature_announcements/feature_announcements_service.dart';
import 'package:vialer/data/API/colltacts/shared_contacts/shared_contacts_service.dart';
import 'package:vialer/data/API/opening_hours_basic/opening_hours_service.dart';
import 'package:vialer/data/API/opening_hours_basic/phone_number_service.dart';
import 'package:vialer/data/API/relations/availability/availability_status_service.dart';
import 'package:vialer/data/API/resgate/resgate.dart';
import 'package:vialer/data/API/voipgrid/voipgrid_service.dart';
import 'package:vialer/data/models/colltacts/contact_populator.dart';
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
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/data/repositories/voicemail/voicemail_account_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/domain/usecases/authentication/request_new_password.dart';
import 'package:vialer/domain/usecases/call_records/client/get_recent_client_calls.dart';
import 'package:vialer/domain/usecases/calling/call_through/normalize_phone_number.dart';
import 'package:vialer/domain/usecases/calling/voip/prepare_voip_preferences.dart';
import 'package:vialer/domain/usecases/calling/voip/register_to_middleware.dart';
import 'package:vialer/domain/usecases/colltacts/shared_contacts/get_shared_contacts.dart';
import 'package:vialer/domain/usecases/user/refresh/refresh_user.dart';

export 'mocks.mocks.dart';

/// Shared mocks for everything resolved through `dependencyLocator`. Register
/// them with `registerMock` from `utils/dependency_locator.dart`.
@GenerateNiceMocks([
  // Repositories
  MockSpec<AppAccountRepository>(),
  MockSpec<AuthRepository>(),
  MockSpec<BuildInfoRepository>(),
  MockSpec<BusinessAvailabilityRepository>(),
  MockSpec<CallThroughRepository>(),
  MockSpec<ClientCallsRepository>(),
  MockSpec<ClientVoipConfigRepository>(),
  MockSpec<ClipboardRepository>(),
  MockSpec<ColleaguesRepository>(),
  MockSpec<ConnectivityRepository>(),
  MockSpec<ContactRepository>(),
  MockSpec<CountryRepository>(),
  MockSpec<DestinationRepository>(),
  MockSpec<EnvRepository>(),
  MockSpec<ErrorTrackingRepository>(),
  MockSpec<FeatureAnnouncementsRepository>(),
  MockSpec<LoggingRepository>(),
  MockSpec<MemoryStorageRepository>(),
  MockSpec<MetricsRepository>(),
  MockSpec<OpeningHoursRepository>(),
  MockSpec<OperatingSystemInfoRepository>(),
  MockSpec<OutgoingNumbersRepository>(),
  MockSpec<PermissionRepository>(),
  MockSpec<PhoneNumberRepository>(),
  MockSpec<RecentCallRepository>(),
  MockSpec<SettingsRepository>(),
  MockSpec<SharedContactsRepository>(),
  MockSpec<StorageRepository>(),
  MockSpec<UserAvailabilityStatusRepository>(),
  MockSpec<UserDetailsRepository>(),
  MockSpec<UserPermissionsRepository>(),
  MockSpec<VoicemailAccountsRepository>(),
  MockSpec<VoipRepository>(),
  // APIs
  MockSpec<BusinessAvailabilityService>(),
  MockSpec<FeatureAnnouncementsService>(),
  MockSpec<OpeningHoursService>(),
  MockSpec<PhoneNumberService>(),
  MockSpec<Resgate>(),
  MockSpec<SharedContactsService>(),
  MockSpec<UserAvailabilityService>(),
  MockSpec<VoipgridService>(),
  // Other injectables
  MockSpec<CallRecordContactPopulator>(),
  MockSpec<GetRecentClientCallsUseCase>(),
  MockSpec<GetSharedContactsUseCase>(),
  MockSpec<NormalizePhoneNumber>(),
  MockSpec<PrepareVoipPreferences>(),
  MockSpec<RefreshUser>(),
  MockSpec<RegisterToMiddlewareUseCase>(),
  MockSpec<RequestNewPassword>(),
  MockSpec<VoipgridApiResourceCollector>(),
  // Plugins
  MockSpec<SharedSecureStorage>(),
])
void main() {}
