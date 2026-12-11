import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_did_change_event.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/business_availability/business_availability_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

/// Registers what changing a temporary redirect needs, including what the
/// user refresh that follows it needs.
class TemporaryRedirectTestSetup {
  late final MockBusinessAvailabilityRepository businessAvailability;
  late final MockMetricsRepository metrics;
  late final StorageRepository storage;
  late final User user;
  final events = <EventBusEvent>[];

  Future<void> register({TemporaryRedirect? current}) async {
    user = TestFactory.user(
      permissions: {Permission.canChangeTemporaryRedirect},
      client: TestFactory.client().copyWith(
        currentTemporaryRedirect: () => current,
      ),
    );
    storage = await registerInMemoryStorage(user: user);
    registerEventBus().stream.listen(events.add);
    registerMock<AuthRepository>(MockAuthRepository());
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    businessAvailability = MockBusinessAvailabilityRepository();
    registerMock<BusinessAvailabilityRepository>(businessAvailability);
    givenCurrent(current);
  }

  /// The temporary redirect the server reports as current.
  void givenCurrent(TemporaryRedirect? redirect) => when(
    businessAvailability.getCurrentTemporaryRedirect(user: anyNamed('user')),
  ).thenAnswer((_) async => redirect);

  List<TemporaryRedirectDidChangeEvent> get redirectEvents =>
      events.whereType<TemporaryRedirectDidChangeEvent>().toList();

  TemporaryRedirect? get storedRedirect =>
      storage.user!.client.currentTemporaryRedirect;
}
