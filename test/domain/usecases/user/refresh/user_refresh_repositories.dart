import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/voipgrid/client_voip_config.dart';
import 'package:vialer/data/repositories/business_availability/business_availability_repository.dart';
import 'package:vialer/data/repositories/business_insights/feature_announcements/feature_announcements_repository.dart';
import 'package:vialer/data/repositories/calling/outgoing_number/outgoing_numbers.dart';
import 'package:vialer/data/repositories/calling/voip/app_account_repository.dart';
import 'package:vialer/data/repositories/calling/voip/client_voip_config_repository.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/opening_hours_basic/opening_hours_repository.dart';
import 'package:vialer/data/repositories/user/details/user_details.dart';
import 'package:vialer/data/repositories/voicemail/voicemail_account_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

/// Registers the repositories behind every `UserRefreshTask`, answering as if
/// nothing changed on the server, so a full refresh can run. Replace any of
/// them with `registerMock` to control a single task.
void registerUserRefreshRepositories({
  List<VoipgridPermission> grantedPermissions = const [],
  ClientVoipConfig? voipConfig,
}) {
  final permissions = MockUserPermissionsRepository();
  registerMock<UserPermissionsRepository>(permissions);
  when(
    permissions.getGrantedPermissions(user: anyNamed('user')),
  ).thenAnswer((_) async => grantedPermissions);

  final outgoingNumbers = MockOutgoingNumbersRepository();
  registerMock<OutgoingNumbersRepository>(outgoingNumbers);
  when(
    outgoingNumbers.getOutgoingNumbersAvailableToClient(any),
  ).thenAnswer((_) async => []);

  final voicemail = MockVoicemailAccountsRepository();
  registerMock<VoicemailAccountsRepository>(voicemail);
  when(voicemail.getVoicemailAccounts(any)).thenAnswer((_) async => []);

  final clientVoipConfig = MockClientVoipConfigRepository();
  registerMock<ClientVoipConfigRepository>(clientVoipConfig);
  final config = voipConfig ?? TestFactory.clientVoipConfig();
  when(clientVoipConfig.get()).thenAnswer((_) async => config);

  final featureAnnouncements = MockFeatureAnnouncementsRepository();
  registerMock<FeatureAnnouncementsRepository>(featureAnnouncements);
  when(
    featureAnnouncements.hasUnreadFeatureAnnouncements(),
  ).thenAnswer((_) async => false);

  final openingHours = MockOpeningHoursRepository();
  registerMock<OpeningHoursRepository>(openingHours);
  when(
    openingHours.getModules(user: anyNamed('user')),
  ).thenAnswer((_) async => []);

  registerMock<AppAccountRepository>(MockAppAccountRepository());
  registerMock<BusinessAvailabilityRepository>(
    MockBusinessAvailabilityRepository(),
  );
  registerMock<DestinationRepository>(MockDestinationRepository());
  registerMock<MetricsRepository>(MockMetricsRepository());
  registerMock<UserDetailsRepository>(MockUserDetailsRepository());
}
