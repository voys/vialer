import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect_did_change_event.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/business_availability/business_availability_repository.dart';
import 'package:vialer/domain/usecases/business_availability/temporary_redirect/get_current_temporary_redirect.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockBusinessAvailabilityRepository businessAvailability;
  late List<EventBusEvent> events;
  late User user;

  setUp(() async {
    user = TestFactory.user();
    await registerInMemoryStorage(user: user);
    events = [];
    registerEventBus().stream.listen(events.add);
    businessAvailability = MockBusinessAvailabilityRepository();
    registerMock<BusinessAvailabilityRepository>(businessAvailability);
  });

  test('returns and announces the current temporary redirect', () async {
    final redirect = TestFactory.temporaryRedirect();
    when(
      businessAvailability.getCurrentTemporaryRedirect(user: anyNamed('user')),
    ).thenAnswer((_) async => redirect);

    expect(await GetCurrentTemporaryRedirect()(), redirect);
    await pumpEventQueue();

    expect(events, [TemporaryRedirectDidChangeEvent(current: redirect)]);
    final captured = verify(
      businessAvailability.getCurrentTemporaryRedirect(
        user: captureAnyNamed('user'),
      ),
    ).captured;
    expect((captured.single as User).uuid, user.uuid);
  });

  test('announces that there is no temporary redirect', () async {
    expect(await GetCurrentTemporaryRedirect()(), isNull);
    await pumpEventQueue();

    expect(events, [TemporaryRedirectDidChangeEvent()]);
  });

  test('announces nothing when fetching fails', () async {
    when(
      businessAvailability.getCurrentTemporaryRedirect(user: anyNamed('user')),
    ).thenAnswer((_) async => throw Exception('offline'));

    await expectLater(GetCurrentTemporaryRedirect()(), throwsException);
    await pumpEventQueue();

    expect(events, isEmpty);
  });
}
