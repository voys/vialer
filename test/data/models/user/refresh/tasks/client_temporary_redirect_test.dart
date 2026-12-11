import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_did_change_event.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/refresh/tasks/client_temporary_redirect.dart';
import 'package:vialer/data/repositories/business_availability/business_availability_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  late MockBusinessAvailabilityRepository repository;
  late List<EventBusEvent> events;

  setUp(() {
    repository = MockBusinessAvailabilityRepository();
    registerMock<BusinessAvailabilityRepository>(repository);
    events = [];
    registerEventBus().stream.listen(events.add);
  });

  test('sets the current temporary redirect of the client', () async {
    final user = TestFactory.user(
      permissions: {Permission.canChangeTemporaryRedirect},
    );
    await registerInMemoryStorage(user: user);
    final redirect = TestFactory.temporaryRedirect();
    when(
      repository.getCurrentTemporaryRedirect(user: anyNamed('user')),
    ).thenAnswer((_) async => redirect);

    final mutator = await const RefreshClientTemporaryRedirect()(user);
    await pumpEventQueue();

    expect(mutator(user).client.currentTemporaryRedirect, redirect);
    expect(
      events.whereType<TemporaryRedirectDidChangeEvent>().single.current,
      redirect,
    );
  });

  test('clears the redirect when there is none any more', () async {
    final user = TestFactory.user(
      permissions: {Permission.canChangeTemporaryRedirect},
    );
    final withRedirect = user.copyWith(
      client: user.client.copyWith(
        currentTemporaryRedirect: TestFactory.temporaryRedirect,
      ),
    );
    await registerInMemoryStorage(user: withRedirect);

    final mutator = await const RefreshClientTemporaryRedirect()(withRedirect);

    expect(mutator(withRedirect).client.currentTemporaryRedirect, isNull);
  });

  test('does nothing without permission to change the redirect', () async {
    final user = TestFactory.user();

    final mutator = await const RefreshClientTemporaryRedirect()(user);

    expect(mutator(user), same(user));
    verifyNever(
      repository.getCurrentTemporaryRedirect(user: anyNamed('user')),
    );
  });
}
